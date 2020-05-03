class CreatePortals < ActiveRecord::Migration[5.2]
  def change
    create_table :portals do |t|
      t.uuid :uuid, default: 'uuid_generate_v4()', null: false, index: true
      t.integer :supplier_id, index: true
      t.integer :customer_id, index: true
      t.uuid :supplier_customer_id, index: true
      t.boolean :public, default: false, index: true
      t.boolean :interactive, default: true
      t.boolean :show_global_status, default: true
      t.boolean :show_stock, default: false
      t.boolean :show_production_status, default: false
      t.integer :minimum_delivery_days, default: 15

      t.timestamps
    end
  end
end
