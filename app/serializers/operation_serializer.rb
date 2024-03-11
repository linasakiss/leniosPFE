class OperationSerializer < ActiveModel::Serializer
  attributes :id, :name, :operation_type, :step, :product_id, :final_product_ref

  has_many :operations_machines do
    object.operations_machines.order(id: :asc)
  end

  def final_product_ref
    object.product.reference
  end
end
