class Product < ApplicationRecord
  include SmartPlannerProductTools
  store :quality_att, coder: JSON
  include Storext.model
  store_attributes :quality_att do
    lead_time Integer, default: 0
    stock_min Integer, default: 0
    stock_max Integer, default: 0
  end
  attr_accessor :order_time

  has_paper_trail

  attribute :max_producable_quantity, default: 0
  attribute :max_producable_quantity_planned, default: 0
  attribute :max_producable_quantity_stock, default: 0
  attribute :unavailable_to_produce, default: false
  attribute :cached_total_demand_quantity, default: 0
  attribute :cached_planned_quantity
  attribute :temporary_reserved_quantity, default: 0

  default_scope { order('is_final_product DESC NULLS LAST, name ASC') }

  validates :foreign_id, uniqueness: { allow_nil: true }
  validates :reference, uniqueness: { allow_blank: true }
  validates :code, uniqueness: { allow_blank: true }
  validates :name, presence: true

  has_many :final_product_associations, foreign_key: 'final_product_id', class_name: 'Association', dependent: :destroy, inverse_of: 'final_product'
  has_many :components, through: :final_product_associations, source: :component
  has_many :component_associations, foreign_key: 'component_id', class_name: 'Association', dependent: :destroy, inverse_of: 'component'
  has_many :transactions, dependent: :restrict_with_error
  has_many :final_products, through: :component_associations, source: :final_product
  has_many :warehouses_products, dependent: :destroy
  has_many :warehouses, -> { order 'quantity desc' }, through: :warehouses_products
  has_many :operations, -> { order 'step asc' }, dependent: :restrict_with_error, inverse_of: :product
  has_many :packagings, dependent: :destroy
  has_many :batches, dependent: :nullify
  has_many :workorders, dependent: :restrict_with_error
  has_many :demand_line_items, dependent: :restrict_with_error
  has_many :consumed_articles, dependent: :restrict_with_error
  has_many :prices, -> { order(created_at: :desc) }, dependent: :destroy, inverse_of: :product
  has_many :productions, dependent: :restrict_with_error
  has_many :boms, dependent: :destroy
  has_many :quality_checks, dependent: :destroy

  belongs_to :foreign_portal, class_name: 'Portal', optional: true
  belongs_to :default_warehouse, class_name: 'Warehouse', optional: true
  has_one :default_bom, -> { default_bom }, class_name: 'Bom', dependent: :destroy, inverse_of: :product
  has_one :active_bom, -> { active_bom }, class_name: 'Bom', dependent: :destroy, inverse_of: :product

  # Deprecated
  belongs_to :company, optional: true
  belongs_to :product_category, optional: true
  has_many :products_categories, foreign_key: :product_uuid, primary_key: :uuid, inverse_of: :product, dependent: :destroy
  has_many :product_categories, through: :products_categories, class_name: 'ProductCategory'

  accepts_nested_attributes_for :product_categories

  scope :semi_finshed, -> { where(is_semi_finished: true) }
  scope :finished, -> { where(is_final_product: true) }

  # Other Associations
  has_one_attached :picture

  # Portal Associations
  has_many :portal_products, foreign_key: :product_uuid, primary_key: :uuid, dependent: :destroy, inverse_of: :product
  has_many :portals, primary_key: :uuid, through: :portal_products, foreign_key: :product_uuid, inverse_of: :portal_products, dependent: :destroy, class_name: 'Portal'

  after_initialize :set_uuid, if: :new_record?

  after_commit :create_bom, on: %i[create]
  after_update :handle_lead_time_update, if: :saved_change_to_lead_time?
  after_update :handle_alert_quantity_min_max_update, if: :saved_change_to_stock_min_or_max?

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    result = result.where(is_component: true) if params[:component].present?

    result = result.where(is_final_product: true) if params[:final].present?

    result = result.where(is_semi_finished: true) if params[:semi_finished].present?

    if params[:search].present?
      search = "%#{params[:search].strip}%"

      result = result.where(
        <<~SQL,
          products.name ILIKE :search
          OR products.reference ILIKE :search
          OR products.customer_reference ILIKE :search
          OR products.foreign_id::text ILIKE :search
        SQL
        search: search
      )
    end

    result = result.where(production_id: params[:production_id]) if params[:production_id]

    result
  end

  def self.ordered_by_reference
    unscope(:order).order(Arel.sql("CASE WHEN reference IS NULL OR reference = '' THEN 1 ELSE 0 END ASC, reference ASC"))
  end

  def generate_uuid
    self.uuid ||= SecureRandom.uuid
  end

  def create_bom
    boms.create(name: name, status: 2)
  end

  def display_name
    first_line = name.dup
    first_line << " (#{code})" if code.present?

    second_line = reference.presence
    second_line = " #{second_line}" if second_line.present?

    [first_line, second_line].compact.join("\n")
  end

  def name_with_reference
    [name, reference].compact.join(' ')
  end

  def reserved_quantities_for_orders
    inbound_ts_orders = transactions.inbound.where.not(order_id: nil).group(:order_id).sum(:quantity)
    outboud_ts_orders = transactions.outbound.where.not(order_id: nil).group(:order_id).sum(:quantity)
    inbound_ts_orders.map do |order_id, quantity|
      reserved_qunatity = quantity - outboud_ts_orders.fetch(order_id, 0)
      reserved_qunatity.positive? ? { Order.find(order_id) => reserved_qunatity } : nil
    end.compact
  end

  def min_sell_price(order_time)
    prices.select { |price| price.price_type == '1' && price.created_at < order_time }.max_by(&:created_at)&.min_sell_price || 0.0
  end

  # def self.max_producable_products_based_on_components_availability_and_schedule
  #   all.map do |product|
  #     product.calculate_max_producable_quantities
  #   end.compact.sort_by do |product|
  #     [product.max_producable_quantity, product.max_producable_quantity_planned, product.max_producable_quantity_stock, (product.cached_total_demand_quantity - product.cached_planned_quantity - product.quantity)]
  #   end.reverse!
  # end

  def default_operation
    operations.first
  end

  def product_name_with_min_sell_price
    min_price = min_sell_price(order_time)

    "<div class='leading-tight'>
        <div class='font-medium text-gray-900'>
          #{name} (min: #{min_price})
        </div>
        <div class='text-xs text-gray-800'>
          #{reference}
        </div>
     </div>"
  end

  def latest_buy_price
    prices.where(price_type: 0).where.not(amount: nil).order(created_at: :desc).first
  end

  def latest_sell_price
    prices.where(price_type: 1).where.not(amount: nil).order(created_at: :desc).first
  end

  def buy_price
    latest_buy_price&.amount
  end

  def buy_price_currency
    latest_buy_price&.currency
  end

  def sell_price
    latest_sell_price&.amount
  end

  def sell_price_currency
    latest_sell_price&.currency
  end

  def add_buy_price(amount)
    prices.create(price_type: 0, amount: amount)
  end

  def add_sell_price(amount)
    prices.create(price_type: 1, amount: amount)
  end

  def material_cost
    raw_cost = components_total_price.is_a?(String) ? 0 : components_total_price
    unless buy_price.nil?
      return raw_cost
    end

    raw_cost
  end

  def all_final_products_ids_recursion
    final_products.flat_map do |final_product|
      final_product.all_final_products_ids_recursion << final_product.id
    end.uniq
  end

  def all_components_recursion
    components.map do |component|
      component.all_components_recursion << component
    end
  end

  def all_required_qty_component_ids_recursion(bom, quantity)
    bom&.associations&.order(:id)&.map do |associ|
      required_quantity = quantity * associ.proportion
      hash = associ.component.default_bom.associations.blank? ? { associ.component.id => required_quantity } : nil
      associ.component.all_required_qty_component_ids_recursion(associ.component.default_bom, required_quantity) << hash
    end
  end

  def all_required_qty_component_refs_recursion(bom, quantity)
    bom.associations&.order(:id)&.map do |associ|
      required_quantity = quantity * associ.proportion
      hash = associ.component.default_bom.associations.blank? ? { associ.component.reference => required_quantity } : nil
      associ.component.all_required_qty_component_refs_recursion(associ.component.default_bom, required_quantity) << hash
    end
  end

  def all_required_qty_component_references_recursion(bom, quantity)
    all_required_qty_component_refs_recursion(bom, quantity).flatten.compact.group_by { |ingredient| ingredient.keys.first }.transform_values { |values| values.sum { |hash| hash.values.first.to_f } }
  end

  def required_row_materials_first_level(bom, quantity)
    return {} if bom.associations.blank?

    result = {}
    bom.associations&.order(:id)&.each do |associ|
      next unless associ.component.reference

      required_quantity = quantity * associ.proportion
      result[associ.component.reference] = required_quantity.to_s
    end
    result
  end

  def all_operations_recursion
    default_bom.components.map do |component|
      component.all_operations_recursion << component.default_operation&.name
    end
  end

  def check_components_prices
    return false unless components.any?

    components.each do |component|
      return true unless component.prices.any?
    end
    false
  end

  def components_total_price
    total = 0
    begin
      default_bom.associations.includes(:component).find_each do |association|
        total += association.component.try(:buy_price) * association.proportion
      end
      total.round(3)
    rescue NoMethodError
      "Veuillez definir les prix d'achat de toutes les matieres pour calucler les couts fixes"
    end
  end

  def calculate_best_path_duration
    components.map do |component|
      component.default_operation.best_path_duration
    end.max
  end

  def reset_and_calculate_global_stock
    self.quantity = warehouses_products.sum(:quantity)
  end

  # Clones specific BOM and associates it with this product
  def clone_bom(old_bom, bom_name = nil, bom_reference = nil)
    bom_name ||= old_bom.name
    new_bom_status = :active
    if boms.count == 1 && boms.first.associations.count < 1 && boms.first.operations.count < 1
      boms.first.destroy
      new_bom_status = :active_default
    end
    new_bom = boms.create(name: bom_name, reference: bom_reference, status: new_bom_status)
    old_bom.associations.each do |association|
      new_bom.associations.create!(association.attributes.except('id', 'created_at', 'updated_at', 'final_product_id', 'bom_id').merge(final_product_id: id))
    end
    old_bom.operations.each do |operation|
      new_bom.operations.create!(operation.attributes.except('id', 'updated_at', 'created_at', 'product_id').merge(product_id: id)).tap do |op|
        operation.operations_machines.each do |operationmachine|
          op.operations_machines.create!(operationmachine.attributes.except('id', 'created_at', 'updated_at', 'operation_id'))
        end
        operation.operation_quality_controls.each do |operationqualitycontrol|
          op.operation_quality_controls.create!(operationqualitycontrol.attributes.except('id', 'created_at', 'updated_at', 'operation_id'))
        end
      end
    end
  end

  def odoo_product
    p = Integrations::Odoo::Models::Product.all.find { |pr| pr.id == reference.to_i } if reference.present?
    p = Integrations::Odoo::Models::Product.archived.find { |pr| pr.id == reference.to_i } if p.blank?
    p
  end

  def bom_by_id(bom_id)
    boms.active_bom.find_by(id: bom_id)
  end

  def set_uuid
    self.uuid ||= SecureRandom.uuid
  end

  def self.smart_find(identifier)
    case identifier.to_s.downcase
    when /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/
      find_by(uuid: identifier.to_s.downcase)
    when /^\d+/
      find_by(id: identifier)
    else
      find_by(reference: identifier.to_s)
    end
  end

  def handle_lead_time_update
    dlc_stock_jobs = Delayed::Job.where('handler LIKE ?', "%DlcStockJob%product_id: #{id}%").where(locked_at: nil).where(failed_at: nil).where(tenant: Apartment::Tenant.current)

    grouped_jobs_by_warehouse_product_id = dlc_stock_jobs.group_by do |job|
      handler_data = job.payload_object
      handler_data.instance_variable_get('@warehouse_product_id')
    end

    grouped_jobs_by_warehouse_product_id.each do |warehouse_product_id, jobs|
      warehouse_product = WarehousesProduct.find_by(id: warehouse_product_id)
      next unless warehouse_product

      warehouse_product.update(dlc_alert_exists: false)
      jobs.each do |job|
        handler_data = job.payload_object
        batch_id = handler_data.instance_variable_get('@batch_id')
        batch = Batch.find(batch_id)
        if batch.expiration_date.present? && lead_time.present?
          job.update(run_at: batch.expiration_date - lead_time.month)
        end
      end
    end
  end

  def saved_change_to_stock_min_or_max?
    saved_change_to_stock_min? || saved_change_to_stock_max?
  end

  def handle_alert_quantity_min_max_update
    quality_att['stock_min'] = 0 if quality_att['stock_min'].blank?
    quality_att['stock_max'] = 0 if quality_att['stock_max'].blank?
    update(quality_att: quality_att)
    warehouses_products = WarehousesProduct.where(product_id: id)

    warehouses_products.find_each do |warehouse_product|
      if stock_min.present? && stock_min.positive? && warehouse_product.quantity.to_f <= stock_min
        warehouse_product.update_columns(stock_min_alert_exists: true)
      else
        warehouse_product.update_columns(stock_min_alert_exists: false)
      end
      if stock_max.present? && stock_max.positive? && warehouse_product.quantity.to_f >= stock_max
        warehouse_product.update_columns(stock_max_alert_exists: true)
      else
        warehouse_product.update_columns(stock_max_alert_exists: false)
      end
    end
  end

  def semi_finished?
    default_bom.associations.any?
  end
end
