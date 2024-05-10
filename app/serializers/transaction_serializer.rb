class TransactionSerializer < ActiveModel::Serializer
  attributes :id, :uuid, :quantity, :transaction_type, :product_ref, :custom_properties, :warehouse_ref, :note, :date, :transactorable_type, :transactorable_id, :remaining_quantity, :reference, :warehouse_name, :batch_ref, :batch_number

  def product_ref
    object.product&.reference
  end

  def warehouse_name
    object.warehouse&.name
  end

  def warehouse_ref
    object.warehouse&.reference
  end

  def batch_ref
    object.batch&.reference
  end

  def batch_number
    object.batch&.number
  end
end
