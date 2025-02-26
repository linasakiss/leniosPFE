class NotifyUserMailer < ApplicationMailer
  def pending_user(pending_user_id, administrator_id)
    @user = User.undeleted_user.find(pending_user_id)
    @administrator = User.undeleted_user.find(administrator_id)
    mail to: @administrator.email, subject: t('.new_user_pending').to_s
  end

  def alert_notification(user, alert, value)
    @user = user
    @alert = alert
    @value = value
    mail(to: @user.email, subject: 'Sensor Alert Notification')
  end
end
