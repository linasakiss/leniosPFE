class AddMachineMetricsFieldsToMachines < ActiveRecord::Migration[6.1]
  def change
    add_column :machines, :opening_time, :float
    add_column :machines, :planned_time, :float
    add_column :machines, :non_conformity_threshold, :float
  end
end
