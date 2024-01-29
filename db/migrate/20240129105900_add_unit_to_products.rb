class AddUnitToProducts < ActiveRecord::Migration[6.1]
  def change
    add_column :products, :unit, :string
    remove_index :products, :reference
    add_index :products, :reference, unique: true, where: "reference IS NOT NULL AND reference != ''"
  end
end
