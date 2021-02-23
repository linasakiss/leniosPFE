class RemoveArchieveFromOrders < ActiveRecord::Migration[5.2]
  def change
    remove_column :orders, :archieve
  end
end
