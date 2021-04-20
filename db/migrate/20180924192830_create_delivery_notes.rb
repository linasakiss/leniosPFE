class CreateDeliveryNotes < ActiveRecord::Migration[5.2]
  def change
    create_table :delivery_notes do |t|
      t.integer :number
      t.integer :company_id
      t.integer :warehouse_id
      t.integer :order_id
      t.string :note
      t.datetime :duedate
      t.timestamps
    end
  end
end
