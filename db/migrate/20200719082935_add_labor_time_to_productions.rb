class AddLaborTimeToProductions < ActiveRecord::Migration[5.2]
  def change
    add_column :productions, :labor_time, :float, default: 0
  end
end
