class AddConfigsToSensors < ActiveRecord::Migration[6.1]
  def change
    add_column :sensors, :configs, :jsonb, null: false, default: '{}'
  end
end
