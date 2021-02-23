class AddArchieveToOrders < ActiveRecord::Migration[5.2]
  def change
    add_column :orders, :archieve, :boolean, default: false
  end
end
