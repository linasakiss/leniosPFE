class AddForeignIdToProducts < ActiveRecord::Migration[6.1]
  def change
    add_column :products, :foreign_id, :integer
    add_index :products, :foreign_id, unique: true, where: 'foreign_id IS NOT NULL'  # Add uniqueness constraint while allowing nil values
  end
end
