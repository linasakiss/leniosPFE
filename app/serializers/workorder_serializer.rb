class WorkorderSerializer < ActiveModel::Serializer
  attributes :id, :product_id, :product_name, :product_ref, :number, :user_id, :product_id, :machine_id, :quantity, :status, :planned_finish_datetime, :produced_quantity, :name, :order_id, :order_ref, :duedate, :user_id

  def product_name
    object.product.name
  end

  def product_ref
    object.product.reference
  end

  def name
    object.order.note
  end

  def order_ref
    object.order.reference
  end

  def order_number
    object.order.number
  end

  def duedate
    object.order.duedate
  end
end
