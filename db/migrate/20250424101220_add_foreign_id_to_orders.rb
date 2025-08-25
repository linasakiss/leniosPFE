class AddForeignIdToOrders < ActiveRecord::Migration[6.1]
  def change
    add_column :orders, :foreign_id, :integer
    add_index :orders, :foreign_id, unique: true, where: 'foreign_id IS NOT NULL'
  end
end
