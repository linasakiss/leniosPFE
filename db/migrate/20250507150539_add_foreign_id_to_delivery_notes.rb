class AddForeignIdToDeliveryNotes < ActiveRecord::Migration[6.1]
  def change
    add_column :delivery_notes, :foreign_id, :integer
    add_index :delivery_notes, :foreign_id, unique: true, where: 'foreign_id IS NOT NULL'
  end
end
