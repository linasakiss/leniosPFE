class AddTransactionableToTransactions < ActiveRecord::Migration[5.2]
  def change
    add_reference :transactions, :transactionable, index: { :name => "index_transactionable_type_and_transactionable_id" }, polymorphic: true
  end
end
