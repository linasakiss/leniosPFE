class CreatePortalOrderItems < ActiveRecord::Migration[5.2]
  def change
    create_table :portal_order_items do |t|
      t.references :portal_order, foreign_key: true, index: true
      t.references :portal_product, foreign_key: true, index: true
      t.uuid :product_uuid, index: true
      t.integer :quantity

      t.timestamps
    end
  end
end
