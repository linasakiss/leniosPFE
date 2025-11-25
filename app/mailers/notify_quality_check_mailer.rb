class NotifyQualityCheckMailer < ApplicationMailer
  def alert(user, product, transaction, warehouse)
    @user = user
    @product = product
    @transaction = transaction
    @warehouse = warehouse
    @quality_check_date = @transaction.next_quality_check_date

    mail(
      to: @user.email,
      subject: "Quality Check Reminder for #{product.name} (Batch #{transaction.batch&.number || 'N/A'})"
    )
  end
end
