class WorkorderSerializer < ActiveModel::Serializer
  attributes :id, :product_name, :product_reference, :number, :user_id, :product_id, :machine_id, :quantity, :status, :planned_finish_datetime, :produced_quantity

  def product_name
    object.product.name
  end

  def product_reference
    object.product.reference
  end
end
