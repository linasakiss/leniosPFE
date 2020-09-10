class AddNoteToWarehouses < ActiveRecord::Migration[5.2]
  def change
    add_column :warehouses, :note, :string
  end
end
