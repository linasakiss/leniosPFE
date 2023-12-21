class OperationSerializer < ActiveModel::Serializer
  attributes :id, :name, :operation_type, :step, :product_id
  has_many :operations_machines
end
