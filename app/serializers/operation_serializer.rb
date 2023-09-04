class OperationSerializer < ActiveModel::Serializer
  attributes :id, :name, :operation_type, :step, :product_id, :created_at, :updated_at
  has_many :operations_machines
end
