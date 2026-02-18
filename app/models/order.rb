class Order < ApplicationRecord
  include WithUUID
  include RailsSortable::Model
  include Storext.model

  store :data, coder: JSON

  has_paper_trail

  set_sortable :sort

  belongs_to :company, optional: true
  belongs_to :customer, optional: true
  belongs_to :ordered_by, polymorphic: true, optional: true
  has_many :productions, dependent: :nullify
  has_many :transactions, dependent: :nullify
  has_many :workorders, dependent: :destroy
  has_many :workorder_productions, through: :workorders, source: :productions
  has_many :demand_line_items, -> { order('created_at') }, inverse_of: :order, dependent: :destroy
  has_one :portal_order, foreign_key: :supplier_order_uuid, primary_key: :uuid, inverse_of: :order, dependent: :nullify
  has_many :origin_documents, as: :origin_document, class_name: 'StockPicking', dependent: :destroy, inverse_of: :origin_document
  has_many :stock_pickings, as: :origin_document, dependent: :destroy, inverse_of: :origin_document
  has_many :origin_documents, as: :documentable, dependent: :destroy, inverse_of: :documentable
  has_many :delivery_notes, dependent: :nullify
  validates :note, presence: true, if: -> { customer.blank? }

  accepts_nested_attributes_for :workorders, reject_if: :all_blank, allow_destroy: true
  accepts_nested_attributes_for :demand_line_items, reject_if: :all_blank, allow_destroy: true
  validates_associated :demand_line_items

  validates :customer, presence: true, if: -> { !internal }
  validates :duedate, presence: true
  validates :number, uniqueness: true # rubocop:disable Rails/UniqueValidationWithoutIndex
  validates :reference, uniqueness: { allow_blank: true }
  validates :foreign_id, uniqueness: { allow_nil: true }

  after_commit :assign_number_and_status, :on_create_integrations_callbacks, on: :create
  after_commit :update_portal_order, :on_update_integrations_callbacks, :update_duedate_workorder, on: :update
  before_destroy :on_destroy_integrations_callbacks
  after_commit :update_totals_cache, on: %i[create update]

  enum step: { 'pending' => 0, 'production' => 1, 'stocked' => 2, 'delivered' => 3, 'archived' => 4 }

  scope :internal, -> { where(internal: true) }
  scope :external, -> { where(internal: false) }

  store_attributes :data do
    user_geolocation String, default: ''
    delivery_geolocation String, default: ''
  end

  def update_portal_order
    return unless portal_order

    portal_order.update_column(:data, portal_order.data.merge(stocked: (step == 'stocked')))
  end

  def user_geolocation_maps_link
    "http://www.google.com/maps/place/#{user_geolocation}"
  end

  def delivery_geolocation_maps_link
    "http://www.google.com/maps/place/#{delivery_geolocation}"
  end

  def on_update_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists?

    Integration.on_update_callbacks(self)
  end

  def on_create_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists?

    Integration.on_create_callbacks(self)
  end

  def on_destroy_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists?

    Integration.on_destroy_callbacks(self)
  end

  def self.filtred_params(params)
    result = current_scope || self
    return result if params.blank?

    result = result.where(step: params[:step]) if params[:step].present?
    result = result.where(customer_id: params[:customer]) if params[:customer].present?

    if params[:product].present? || params[:search].present?
      result = result.left_joins(:customer)
                     .left_joins(demand_line_items: :product)
    end

    if params[:product].present?
      result = result.where(products: { id: params[:product] })
    end

    if params[:search].present?
      search_value = "%#{params[:search].strip}%"

      result = result.where(
        <<~SQL,
          orders.reference ILIKE :search
          OR customers.name ILIKE :search
          OR orders.note ILIKE :search
          OR CAST(orders.number AS VARCHAR) ILIKE :search
          OR products.name ILIKE :search
          OR products.reference ILIKE :search
        SQL
        search: search_value
      )
    end

    if params[:since].present? && params[:till].present?
      result = result.where(orders: { duedate: params[:since]..params[:till] })
    elsif params[:since].present?
      result = result.where('orders.duedate >= ?', params[:since])
    elsif params[:till].present?
      result = result.where('orders.duedate <= ?', params[:till])
    end

    result.distinct
  end

  def clean_workorders
    @clean_workorders = workorders.external.group(:product).sum(:quantity)
  end

  def produced_quantity_for_product(product)
    workorder_productions.where(product: product).sum(:quantity)
  end

  def line_item_stocked
    demand_line_items.includes(:product, :workorders).each_with_object({}) do |line_item, hash|
      incoming_quantity = line_item.product.productions.joins(:warehouse_transactions).where(warehouse_transactions: { transaction_type: :in }, order_id: id).sum('warehouse_transactions.quantity')
      outgoing_quantity = line_item.product.transactions
                                   .where(transaction_type: :out, order_id: id)
                                   .sum(:quantity)
      stocked_quantity = incoming_quantity - outgoing_quantity
      hash[line_item.id] = stocked_quantity
    end
  end

  def total_stocked
    line_item_stocked.values.sum
  end

  def self.smart_find(identifier)
    case identifier.to_s.downcase
    when /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/
      find_by(uuid: identifier.to_s.downcase)
    when /^\d+/
      find_by(number: identifier)
    else
      find_by(reference: identifier.to_s)
    end
  end

  def beautiful_number
    number.to_s.rjust(4, '0')
  end

  def customized_number
    prefix = customer&.name || note
    "#{reference} | #{prefix&.truncate(33)} - #{beautiful_number}"
  end

  def assign_number_and_status
    return if rake_command?

    if number.blank?
      new_number = Order.maximum(:number).to_i + 1
      update(number: new_number)
    end

    update(color: choose_color(number))
    pending! if step.blank?
  end

  def choose_color(number)
    generator = ColorGenerator.new saturation: 0.73, lightness: 0.68

    (number % 16).times do
      generator.create_hex
    end

    generator.create_hex
  end

  def delivery_status
    return nil if demand_line_items.empty?

    quantity_delivered_map = Hash.new(0)

    delivery_notes.each do |delivery_note|
      delivery_note.transactions.each do |transaction|
        quantity_delivered_map[transaction.product_id] += transaction.quantity
      end
    end

    nothing_delivered = true
    all_totally_delivered = true

    demand_line_items.group_by(&:product_id).each do |product_id, line_items|
      ordered_quantity   = line_items.sum(&:quantity)
      delivered_quantity = quantity_delivered_map[product_id]

      if delivered_quantity.positive?
        nothing_delivered = false
        all_totally_delivered &&= (delivered_quantity >= ordered_quantity)
      else
        all_totally_delivered = false
      end
    end

    return nil if nothing_delivered
    return 'totally_delivered' if all_totally_delivered

    'partially_delivered'
  end

  def partially_produced?
    return true if productions.any?

    return true if Production.where(workorder: workorders.external).any?

    false
  end

  def copy_clean_workorders_in_demand_line_items!
    return if demand_line_items.any?

    clean_workorders.each do |wo|
      DemandLineItem.create(order: self, product: wo[0], quantity: wo[1], duedate: duedate)
    end
  end

  def odoo_workorder
    Integrations::Odoo::Models::ManufacturingOrder.find reference if reference
  end

  def consumed_articles_with_waste
    ConsumedArticle.includes(:product).where(production_id: production_ids).group('products.id', 'products.name', 'products.reference').sum(:quantity)
  end

  def consumed_articles_without_waste
    ConsumedArticle.includes(:product).where(production_id: production_ids).group('products.id', 'products.name', 'products.reference').sum(:quantity).map do |k, v|
      waste_qty = Waste.where(production_id: production_ids, product_id: k[0]).sum(:quantity)
      diff = v - waste_qty
      [k, diff]
    end
  end

  def rake_command?
    ENV['_']&.include? 'rake'
  end

  def update_duedate_workorder
    return unless workorders

    workorders.update_all(duedate: duedate)
  end

  def update_totals_cache
    agg = demand_line_items
          .unscope(:order)
          .select(
            "COALESCE(SUM(estimated_min), 0) AS est_min,
         COALESCE(SUM(estimated_max), 0) AS est_max,
         COALESCE(SUM(remaining_min), 0) AS rem_min,
         COALESCE(SUM(remaining_max), 0) AS rem_max"
          )
          .take

    totals = {
      order_totals: {
        estimated_min: agg[:est_min].to_f,
        estimated_max: agg[:est_max].to_f,
        remaining_min: agg[:rem_min].to_f,
        remaining_max: agg[:rem_max].to_f
      }
    }

    update_column(:totals_cache, totals)
  end

  def compute_product_estimates(product, quantity, scoped_workorders, visited_products)
    return { estimated_min: 0, estimated_max: 0, remaining_min: 0, remaining_max: 0 } if visited_products.include?(product.id)

    visited_products << product.id

    total_estimated_min = 0.0
    total_estimated_max = 0.0
    total_remaining_min = 0.0
    total_remaining_max = 0.0

    workorders = scoped_workorders.select { |wo| wo.product_id == product.id }

    product.operations.each do |operation|
      oms = operation.operations_machines.select { |om| om.batch_size.to_f.positive? }
      next if oms.empty?

      time_per_unit_values = oms.map { |om| om.batch_duration.to_f / om.batch_size }
      min_time_per_unit = time_per_unit_values.min
      max_time_per_unit = time_per_unit_values.max

      estimated_min = quantity * min_time_per_unit
      estimated_max = quantity * max_time_per_unit

      produced_time_min = 0.0
      produced_time_max = 0.0

      workorders.each do |wo|
        wo.productions.where(operation_id: operation.id).pluck(:quantity).each do |qty|
          produced_time_min += qty.to_f * min_time_per_unit
          produced_time_max += qty.to_f * max_time_per_unit
        end
      end

      remaining_min = [estimated_min - produced_time_min, 0].max
      remaining_max = [estimated_max - produced_time_max, 0].max

      total_estimated_min += estimated_min
      total_estimated_max += estimated_max
      total_remaining_min += remaining_min
      total_remaining_max += remaining_max
    end

    if product.default_bom&.associations
      product.default_bom.associations.each do |assoc|
        component = Product.find_by(id: assoc.component_id)
        next unless component

        component_quantity = assoc.proportion.to_f * quantity

        component_totals = compute_product_estimates(component, component_quantity, scoped_workorders, visited_products)

        total_estimated_min += component_totals[:estimated_min]
        total_estimated_max += component_totals[:estimated_max]
        total_remaining_min += component_totals[:remaining_min]
        total_remaining_max += component_totals[:remaining_max]
      end
    end

    {
      estimated_min: total_estimated_min,
      estimated_max: total_estimated_max,
      remaining_min: total_remaining_min,
      remaining_max: total_remaining_max
    }
  end
end
