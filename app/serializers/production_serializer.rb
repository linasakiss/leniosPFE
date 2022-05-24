class ProductionSerializer < ActiveModel::Serializer
  attributes :uuid, :number, :user_id, :end_date, :product_id, :product_name, :product_ref, :machine_id, :quantity, :defective_quantity, :duration, :labor_time, :order_id, :workorder_id

  has_many :consumed_articles

  def end_date
    object.date
  end

  def product_name
    object.product.name
  end

  def product_ref
    object.product.reference
  end
end
