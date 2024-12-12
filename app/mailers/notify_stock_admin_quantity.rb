class NotifyStockAdminQuantity < ApplicationMailer
  def max_stock(administrator_id, product, warehouse)
    @warehouse = warehouse
    @product_details = Product.find(product)
    @product = WarehousesProduct.find_by(warehouse_id: warehouse.id, product_id: product)
    @administrator = User.undeleted_user.find(administrator_id)
    @support_email = 'contact@leanios.com'
    mail to: @administrator.email, subject: t('.stock_quantity')
  end

  def min_stock(administrator_id, product, warehouse)
    @warehouse = warehouse
    @product_details = Product.find(product)
    @product = WarehousesProduct.find_by(warehouse_id: warehouse.id, product_id: product)
    @administrator = User.undeleted_user.find(administrator_id)
    @support_email = 'contact@leanios.com'
    mail to: @administrator.email, subject: t('.stock_quantity')
  end
end
