class DemandLineItem < ApplicationRecord
  include Storext.model

  store :data, coder: JSON

  validate :validate_minimum_sel_price

  belongs_to :product
  belongs_to :order, optional: true
  has_many :workorders, dependent: :destroy
  has_one :price, as: :source, dependent: :destroy, inverse_of: :source

  scope :internal, -> { where(order: nil) }
  scope :internal_open, -> { internal.where('duedate > ? OR status = ?', Time.zone.today, 0) }

  enum status: { open: 0, closed: 1 }

  after_commit :update_or_create_workorder, :update_sell_price, on: %i[create update]

  store_attributes :data do
    unit_sell_price Float, default: 0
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
    order_time = order.persisted? ? order.created_at : Time.zone.now
    min_sell_price = Price.where(product: product, price_type: 1).where('created_at < ?', order_time).last&.min_sell_price
    return if product.blank?
    return true if min_sell_price.to_f.zero?

    return true unless unit_sell_price.to_f < min_sell_price

    errors.add :unit_sell_price, :min_sell_price_not_met
  end

  def update_or_create_workorder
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
    price&.update_columns(product_id: product.id, amount: unit_sell_price) || Price.create(product: product, price_type: 1, amount: unit_sell_price, source: self)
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
