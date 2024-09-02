class AddAlertsToWarehousesProducts < ActiveRecord::Migration[6.1]
  def change
    add_column :warehouses_products, :stock_max_alert_exists, :boolean, default: false
    add_column :warehouses_products, :stock_min_alert_exists, :boolean, default: false
    add_column :warehouses_products, :dlc_alert_exists, :boolean, default: false
  end
end
