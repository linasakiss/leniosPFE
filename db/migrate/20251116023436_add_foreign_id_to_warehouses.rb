class AddForeignIdToWarehouses < ActiveRecord::Migration[6.1]
  def change
    add_column :warehouses, :foreign_id, :integer
    add_index :warehouses, :foreign_id, unique: true, where: 'foreign_id IS NOT NULL'
  end
end
