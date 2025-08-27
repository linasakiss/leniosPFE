class NotifyQualityCheckMailer < ApplicationMailer
  def alert(user, product, batch, warehouse)
    @user = user
    @product = product
    @batch = batch
    @warehouse = warehouse
    @quality_check_date = @batch.next_quality_check_date

    mail(
      to: @user.email,
      subject: "Quality Check Reminder for #{product.name} (Batch #{batch.number})"
    )
  end
end
