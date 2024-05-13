class AddAlertExistsToTransaction < ActiveRecord::Migration[6.0]
  def change
    add_column :products, :stock_min_alert_exists, :boolean, default: false
    add_column :products, :stock_max_alert_exists, :boolean, default: false
    add_column :products, :dlc_alert_exists, :boolean, default: false
  end
end
