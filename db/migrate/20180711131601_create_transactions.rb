class CreateTransactions < ActiveRecord::Migration[5.0]
  def change
    create_table :transactions do |t|
      t.float :quantity
      t.integer :transaction_type
      t.references :product, null: false, foreign_key: true
      t.integer :warehouse_id, foreign_key: true
      t.timestamps
    end
  end
end
