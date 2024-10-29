class AddHourlyLaborCostToOperators < ActiveRecord::Migration[6.1]
  def change
    add_column :operators, :hourly_labor_cost, :float
  end
end
