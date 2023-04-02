class CreateSensors < ActiveRecord::Migration[6.1]
  def change
    create_table :sensors do |t|
      t.string :name
      t.integer :machine_id
      t.string :uuid
      t.string :type
      t.string :sensor_type
      t.string :status

      t.timestamps
    end
  end
end
