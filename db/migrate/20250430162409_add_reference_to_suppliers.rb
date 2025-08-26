class AddReferenceToSuppliers < ActiveRecord::Migration[6.1]
  def change
    add_column :suppliers, :reference, :string
  end
end
