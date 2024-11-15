class AddDescriptionToWarehousesProducts < ActiveRecord::Migration[6.1]
  def change
    add_column :warehouses_products, :description, :text
  end
end
