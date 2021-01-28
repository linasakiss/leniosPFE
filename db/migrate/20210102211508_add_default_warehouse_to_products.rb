class AddDefaultWarehouseToProducts < ActiveRecord::Migration[5.2]
  def change
    add_reference :products, :default_warehouse, foreign_key: { to_table: :warehouses }
    add_column :warehouses_products, :min_quantity, :float
    add_column :warehouses_products, :max_quantity, :float
  end
end
