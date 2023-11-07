class ProductionSerializer < ActiveModel::Serializer
  attributes :uuid, :number, :workorder_id, :workorder_ref, :order_id, :order_ref, :user_id, :username, :end_date, :product_id, :product_name, :product_ref, :machine_id, :machine_ref, :quantity, :duration, :total_weight, :unit_weight, :defective_quantity, :performance, :quality, :labor_time, :custom_properties

  has_many :consumed_articles

  def end_date
    object.date
  end

  def product_name
    object.product.name
  end

  def product_ref
    object.product&.reference
  end

  def machine_ref
    object.machine&.reference
  end

  def workorder_ref
    object.workorder&.reference
  end

  def order_ref
    object&.order&.reference
  end

  def username
    object.user&.full_name
  end
end
