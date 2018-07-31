class CreateWarehousesProducts < ActiveRecord::Migration[5.2]
  def change
    create_table :warehouses_products do |t|
      t.references :warehouse, foreign_key: true
      t.references :product, foreign_key: true
      t.float :quantity, default: 0.0
    end
  end
end
