class NotifyStockAdminQuantity < ApplicationMailer
  def max_stock(administrator_id, product)
    @product = Product.find(product)
    @administrator = User.undeleted_user.find(administrator_id)
    @support_email = 'contact@leanios.com'
    mail to: @administrator.email, subject: t('.stock_quantity')
  end

  def min_stock(administrator_id, product)
    @product = Product.find(product)
    @administrator = User.undeleted_user.find(administrator_id)
    @support_email = 'contact@leanios.com'
    mail to: @administrator.email, subject: t('.stock_quantity')
  end
end
