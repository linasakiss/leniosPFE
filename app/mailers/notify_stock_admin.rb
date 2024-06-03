class NotifyStockAdmin < ApplicationMailer
  def stock_admin(administrator_id, batch_id)
    @administrator = User.undeleted_user.find(administrator_id)
    @batch = Batch.find(batch_id)
    @support_email = 'contact@leanios.com'
    mail to: @administrator.email, subject: t('.batch_expiration_date')
  end
end
