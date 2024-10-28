class AddConsumedElectricityCostToProductions < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :consumed_electricity_cost, :float
    add_column :productions, :consumed_electricity_unit, :string
  end
end
