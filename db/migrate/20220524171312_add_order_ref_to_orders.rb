class AddOrderRefToOrders < ActiveRecord::Migration[5.2]
  def change
    add_column :orders, :reference, :string
    add_index :orders, :number, unique: true
    add_index :orders, :reference, unique: true
  end
end
