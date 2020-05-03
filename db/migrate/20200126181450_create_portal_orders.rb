class CreatePortalOrders < ActiveRecord::Migration[5.2]
  def change
    create_table :portal_orders do |t|
      t.uuid :uuid, default: 'uuid_generate_v4()', null: false, index: true
      t.datetime :duedate
      t.integer :status, index: true, default: 0
      t.uuid :customer_supply_order_uuid
      t.uuid :supplier_order_uuid
      t.string :note
      t.string :number
      t.uuid :customer_user_uuid
      t.references :portal, foreign_key: true, index: true
      t.uuid :user_uuid, foreign_key: true, index: true

      t.timestamps
    end
  end
end
