class TransactionSerializer < ActiveModel::Serializer
  attributes :id, :uuid, :quantity, :transaction_type, :product_ref, :warehouse_ref, :note, :date, :transactorable_type, :transactorable_id, :batch_id, :remaining_quantity, :reference

  def product_ref
    object.product.reference
  end

  def warehouse_ref
    object.warehouse.reference
  end
end
