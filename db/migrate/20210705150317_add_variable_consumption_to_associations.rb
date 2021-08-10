class AddVariableConsumptionToAssociations < ActiveRecord::Migration[5.2]
  def change
    add_column :associations, :variable_consumption, :boolean, default: false
  end
end
