class AddConsumedElectricityToProductions < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :consumed_electricity, :float
  end
end
