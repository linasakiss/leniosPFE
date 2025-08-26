class AddForeignIdToTransaction < ActiveRecord::Migration[6.1]
  def change
    add_column :transactions, :foreign_id, :integer
    add_index :transactions, :foreign_id, unique: false, where: 'foreign_id IS NOT NULL'
  end
end
