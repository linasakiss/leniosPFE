class AddForeignIdToSuppliers < ActiveRecord::Migration[6.1]
  def change
    add_column :suppliers, :foreign_id, :integer
    add_index :suppliers, :foreign_id, unique: true, where: 'foreign_id IS NOT NULL'
  end
end
