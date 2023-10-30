class AddDefaultToTotalQty < ActiveRecord::Migration[6.0]
  def up
    change_column :productions, :total_qty, :float, default: 0.0
  end

  def down
    change_column :productions, :total_qty, :float, default: nil
  end
end
