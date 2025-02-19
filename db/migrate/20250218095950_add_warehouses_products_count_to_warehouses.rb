class AddWarehousesProductsCountToWarehouses < ActiveRecord::Migration[6.1]
  def change
    add_column :warehouses, :warehouses_products_count, :integer, default: 0
    Warehouse.reset_column_information
    Warehouse.find_each do |warehouse|
      Warehouse.reset_counters(warehouse.id, :warehouses_products)
    end
  end
end
