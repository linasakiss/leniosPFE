class AddDeliveryNoteIdToTransactions < ActiveRecord::Migration[5.2]
  def change
    add_column :transactions, :delivery_note_id, :integer
  end
end
