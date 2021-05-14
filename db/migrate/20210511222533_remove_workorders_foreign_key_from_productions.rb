class RemoveWorkordersForeignKeyFromProductions < ActiveRecord::Migration[5.2]
  def change
    remove_foreign_key :productions, :workorders
  end
end
