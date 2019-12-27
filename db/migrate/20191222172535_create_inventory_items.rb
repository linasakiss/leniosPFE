class CreateInventoryItems < ActiveRecord::Migration[5.2]
  def change
    create_table :inventory_items do |t|
      t.references :product, foreign_key: true
      t.float :quantity
      t.float :balance_accuracy
      t.references :inventory, foreign_key: true, index: true

      t.timestamps
    end
  end
end
