class CreateInventories < ActiveRecord::Migration[5.2]
  def change
    create_table :inventories do |t|
      t.datetime :date
      t.string :number
      t.string :note
      t.integer :status, default: 0, index: true
      t.boolean :sync_stock, default: true, index: true
      t.float :balance_accuracy
      t.references :user, foreign_key: true
      t.references :warehouse, foreign_key: true, index: true
      t.uuid :uuid, default: 'uuid_generate_v4()', null: false, index: true

      t.timestamps
    end
  end
end
