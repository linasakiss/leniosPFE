class AddUnitToProducts < ActiveRecord::Migration[6.1]
  def up
    add_column :products, :unit, :string unless column_exists?(:products, :unit)
    remove_index :products, :reference if index_exists?(:products, :reference)
    add_index :products, :reference, unique: true, where: "reference IS NOT NULL AND reference != ''"
  end

  def down
    remove_column :products, :unit if column_exists?(:products, :unit)
    remove_index :products, :reference
  end
end
