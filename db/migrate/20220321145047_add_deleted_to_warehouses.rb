class AddDeletedToWarehouses < ActiveRecord::Migration[5.2]
  def change
    add_column :warehouses, :deleted, :boolean, default: false
  end
end
