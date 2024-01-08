class ChangeCustomersReferenceIndex < ActiveRecord::Migration[6.1]
  def change
    remove_index :customers, :reference
    add_index :customers, :reference, unique: true, where: "reference IS NOT NULL AND reference != ''"
    remove_index :machines, :reference
    add_index :machines, :reference, unique: true, where: "reference IS NOT NULL AND reference != ''"
  end
end
