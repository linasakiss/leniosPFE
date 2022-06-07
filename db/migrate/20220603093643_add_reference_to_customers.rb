class AddReferenceToCustomers < ActiveRecord::Migration[5.2]
  def change
    add_column :customers, :reference, :string
    add_index :customers, :reference, unique: true
  end
end
