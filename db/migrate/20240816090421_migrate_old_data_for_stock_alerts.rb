class MigrateOldDataForStockAlerts < ActiveRecord::Migration[6.1]
  def change
    Company.all.each do |company|
      Apartment::Tenant.switch! company.subdomain

      WarehousesProduct.all.each do |warehouse_product|
        warehouse_product.update(stock_min_alert_exists: true) if warehouse_product.product.stock_min_alert_exists
        warehouse_product.update(stock_max_alert_exists: true) if warehouse_product.product.stock_max_alert_exists
        warehouse_product.update(dlc_alert_exists: true) if warehouse_product.product.dlc_alert_exists
      end
    end
  end
end
