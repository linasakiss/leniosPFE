class AddReferenceToWastes < ActiveRecord::Migration[6.1]
  def change
    add_column :wastes, :reference, :string
    add_index :wastes, :reference, unique: true, where: 'reference IS NOT NULL'
  end
end
