class AddOtDataToSensors < ActiveRecord::Migration[6.1]
  def change
    add_column :sensors, :ot_data, :jsonb, null: false, default: {}
  end
end
