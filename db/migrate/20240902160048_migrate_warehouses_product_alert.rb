class MigrateWarehousesProductAlert < ActiveRecord::Migration[6.1]
  def change
    WarehousesProduct.all.each do |warehouse_product|
      warehouse_product.update(stock_min_alert_exists: true) if warehouse_product.product.stock_min_alert_exists
      warehouse_product.update(stock_max_alert_exists: true) if warehouse_product.product.stock_max_alert_exists
      warehouse_product.update(dlc_alert_exists: true) if warehouse_product.product.dlc_alert_exists
    end
  end
end
