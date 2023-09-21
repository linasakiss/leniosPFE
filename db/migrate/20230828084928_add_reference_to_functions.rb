class AddReferenceToFunctions < ActiveRecord::Migration[6.1]
  def change
    add_column :functions, :reference, :string
    add_index :functions, :reference, unique: true, where: "(reference <> '')"
  end
end
