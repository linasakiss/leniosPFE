class ModifyTransactions < ActiveRecord::Migration[6.1]
  def change
    change_table :transactions do |_t|
      add_reference :transactions, :stock_picking, foreign_key: true
    end
  end
end
