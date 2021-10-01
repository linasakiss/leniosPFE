class AddRemainingQuantityToTransactions < ActiveRecord::Migration[5.2]
  def change
    add_column :transactions, :remaining_quantity, :float, default: 0.0
  end
end
