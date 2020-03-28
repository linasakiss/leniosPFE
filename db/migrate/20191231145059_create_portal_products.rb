class CreatePortalProducts < ActiveRecord::Migration[5.2]
  def change
    create_table :portal_products do |t|
      t.references :portal, foreign_key: true
      t.uuid :product_uuid, index: true
      t.integer :min_quantity
      t.integer :max_quantity

      t.timestamps
    end
  end
end
