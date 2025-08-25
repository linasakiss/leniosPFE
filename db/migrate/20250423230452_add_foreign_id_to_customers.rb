class AddForeignIdToCustomers < ActiveRecord::Migration[6.1]
  def change
    add_column :customers, :foreign_id, :integer
    add_index :customers, :foreign_id, unique: true, where: 'foreign_id IS NOT NULL'
  end
end
