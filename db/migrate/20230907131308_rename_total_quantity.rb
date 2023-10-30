class RenameTotalQuantity < ActiveRecord::Migration[6.1]
  def change
    rename_column :productions, :total_quantity, :total_qty
  end
end
