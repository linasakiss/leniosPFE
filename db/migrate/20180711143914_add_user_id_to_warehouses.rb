class AddUserIdToWarehouses < ActiveRecord::Migration[5.0]
  def change
    add_column :warehouses, :user_id, :integer
  end
end
