class CreateAlerts < ActiveRecord::Migration[6.1]
  def change
    create_table :alerts do |t|
      t.integer :max_value
      t.integer :min_value
      t.integer :threshold
      t.string :alert_type

      t.timestamps
    end
  end
end
