class AddInternalToOrders < ActiveRecord::Migration[5.2]
  def change
    add_column :orders, :internal, :boolean, default: false

    add_index :orders, :internal
  end
end
