class WorkorderSerializer < ActiveModel::Serializer
  attributes :number, :user_id, :product_id, :machine_id, :quantity, :status, :planned_finish_datetime, :produced_quantity
end
