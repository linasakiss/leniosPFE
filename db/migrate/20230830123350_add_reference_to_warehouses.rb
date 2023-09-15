class AddReferenceToWarehouses < ActiveRecord::Migration[6.1]
  def change
    add_column :warehouses, :reference, :string
    add_index :warehouses, :reference
  end
end
