class AddNoteToCustomers < ActiveRecord::Migration[5.2]
  def change
    add_column :customers, :note, :text
  end
end
