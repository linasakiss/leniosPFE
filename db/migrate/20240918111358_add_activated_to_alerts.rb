class AddActivatedToAlerts < ActiveRecord::Migration[6.1]
  def change
    add_column :alerts, :activated, :boolean
  end
end
