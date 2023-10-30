class AddTotalQuantityToProduction < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :total_quantity, :float, default: 0
  end
end
