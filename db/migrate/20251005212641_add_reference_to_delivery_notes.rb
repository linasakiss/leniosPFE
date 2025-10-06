class AddReferenceToDeliveryNotes < ActiveRecord::Migration[6.1]
  def change
    add_column :delivery_notes, :reference, :string
    add_index :delivery_notes, :reference, unique: true
  end
end
