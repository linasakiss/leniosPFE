class DemandLineItem < ApplicationRecord
  include Storext.model

  store :data, coder: JSON
  validate :product_not_used_in_other_line_items
  validate :validate_minimum_sel_price

  belongs_to :product
  belongs_to :order, optional: true
  has_many :workorders, dependent: :destroy
  has_one :price, as: :source, dependent: :destroy, inverse_of: :source

  scope :internal, -> { where(order: nil) }
  scope :internal_open, -> { internal.where('duedate > ? OR status = ?', Time.zone.today, 0) }

  enum status: { open: 0, closed: 1 }

  after_commit :update_or_create_workorder, :update_sell_price, :update_line_item_total_sell_price, on: %i[create update]
  after_commit :on_update_integrations_callbacks, on: :update

  after_save :update_estimates
  after_destroy { order&.update_totals_cache }

  # Recalculate full estimate only when created/updated
  def update_estimates
    return unless order && product

    totals = order.compute_product_estimates(product, quantity, order.workorders, Set.new)

    update_columns(
      estimated_min: totals[:estimated_min],
      estimated_max: totals[:estimated_max],
      remaining_min: totals[:remaining_min],
      remaining_max: totals[:remaining_max],
      updated_at: Time.current
    )

    order.update_totals_cache
  end

  def refresh_remaining_times
    return unless order && product

    totals = order.compute_product_estimates(product, quantity, order.workorders, Set.new)

    update_columns(
      remaining_min: totals[:remaining_min],
      remaining_max: totals[:remaining_max],
      updated_at: Time.current
    )

    order.update_totals_cache
  end
  store_attributes :data do
    unit_sell_price Float, default: 0
  end

  def on_update_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists?

    Integration.on_update_callbacks(order) if order
  end

  def self.filtred_params(params)
    result = current_scope || self

    return result if params.nil?

    # result = result.joins(:product, :machine).where('products.name ILIKE :search OR machines.name ILIKE :search OR productions.number ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?

    result = result.includes(:order).where('orders.duedate >= ?', params[:since]) if params[:since]

    result = result.includes(:order).where('orders.duedate <= ?', params[:till]) if params[:till]

    result = result.where(user_id: params[:user_id]) if params[:user_id]

    result = result.includes(:product).where(products: { name: params[:product_name] }) if params[:product_name]

    result = result.where(product_id: params[:product_id]) if params[:product_id]

    result = result.where(status: params[:status]) if params[:status]

    result
  end

  def validate_minimum_sel_price
    return true unless product

    order_time = order.persisted? ? order.created_at : Time.zone.now
    min_sell_price = product.min_sell_price(order_time)
    return true if min_sell_price.zero?

    return true unless unit_sell_price.to_f < min_sell_price

    errors.add :unit_sell_price, :min_sell_price_not_met
  end

  def product_not_used_in_other_line_items
    return true unless order && product_id

    existing = order.demand_line_items.any? { |item| item != self && item.product_id == product_id }

    errors.add :product_id if existing
  end

  def update_or_create_workorder
    return unless order && product

    old_product_id = product_id_before_last_save

    if old_product_id.present? && old_product_id != product_id

      old_workorders = order.workorders.where(product_id: old_product_id, demand_line_item_id: id)
      old_workorders.destroy_all
    end

    related_workorders = order.workorders.where(product: product) || workorders
    if related_workorders.any?
      related_workorders.each do |workorder|
        workorder.update(demand_line_item_id: id, product: product)
      end
      quantity_diff = quantity - related_workorders.sum(:quantity)
      return if quantity_diff.zero?

      sum = related_workorders.last.quantity + quantity_diff
      if sum.positive?
        related_workorders.last.update(quantity: sum)
      else
        related_workorders.first.update(quantity: related_workorders.first.quantity + sum)
      end
    else
      workorders.create(product: product, quantity: quantity, order: order, internal: order.internal)
    end
  end

  def update_sell_price
    currency = Company.find_by(subdomain: Apartment::Tenant.current)&.settings&.dig('default_currency') || 'TND'
    price&.update_columns(product_id: product.id, amount: unit_sell_price, currency: currency) || Price.create(product: product, price_type: 1, amount: unit_sell_price, currency: currency, source: self)
  end

  def update_line_item_total_sell_price
    update_column(:total_sell_price, unit_sell_price * quantity)
  end

  def self.records_grouped_by_calander_week(field = 'created_at')
    all.each_with_object({}) do |line_item, hash|
      week_nbr = line_item.send(field).strftime('%U').to_i.zero? ? 52 : line_item.send(field).strftime('%U').to_i
      hash[week_nbr] = [] unless hash[line_item.send(field).strftime('%U').to_i]
      hash[week_nbr] << line_item
    end
  end

  def duedate_week_number
    duedate.strftime('%U').to_i.zero? ? 52 : duedate.strftime('%U').to_i
  end
end
