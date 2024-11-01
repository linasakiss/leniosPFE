class AddCostToWorkorders < ActiveRecord::Migration[6.1]
  def change
    add_column :workorders, :cost, :float
  end
end
