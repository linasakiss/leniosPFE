class TransactionSerializer < ActiveModel::Serializer
  attributes :id, :uuid, :quantity, :transaction_type, :product_id, :warehouse_id, :note, :date, :transactorable_type, :transactorable_id, :batch_id, :remaining_quantity
end
