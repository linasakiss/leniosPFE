class AddSortToOrders < ActiveRecord::Migration[5.2]
  def change
    add_column :orders, :sort, :integer
  end
end
