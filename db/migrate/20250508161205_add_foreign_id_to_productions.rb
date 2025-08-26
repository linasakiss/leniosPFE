class AddForeignIdToProductions < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :foreign_id, :integer
    add_index :productions, :foreign_id, unique: true, where: 'foreign_id IS NOT NULL'
  end
end
