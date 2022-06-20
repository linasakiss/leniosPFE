class AddReferenceToMachines < ActiveRecord::Migration[5.2]
  def change
    add_column :machines, :reference, :string
    add_index :machines, :reference, unique: true
  end
end
