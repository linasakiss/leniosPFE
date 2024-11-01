class AddCostToProductions < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :cost, :float
  end
end
