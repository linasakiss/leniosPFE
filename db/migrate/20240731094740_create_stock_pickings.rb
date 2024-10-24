class CreateStockPickings < ActiveRecord::Migration[6.0]
  def change
    create_table :stock_pickings do |t|
      t.references :product, foreign_key: true
      t.uuid :uuid, default: 'uuid_generate_v4()', null: false, index: true
      t.datetime :duedate
      t.references :origin_location, polymorphic: true, index: { name: 'index_origin_location' }
      t.references :destination_location, polymorphic: true, index: { name: 'index_destination_location' }
      t.float :quantity
      t.integer 'status', default: 0
      t.float :remaining_quantity
      t.references :batch, foreign_key: true
      t.references :origin_document, polymorphic: true, index: { name: 'index_origin_document' }
      t.timestamps
    end
  end
end
