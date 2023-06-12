class AddIndexToSensors < ActiveRecord::Migration[6.1]
  def change
    add_index :sensors, :machine_id, name: 'index_sensors_on_machine_id'
  end
end
