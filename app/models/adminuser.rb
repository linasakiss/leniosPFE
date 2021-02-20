class Adminuser < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable and :omniauthable
  devise :database_authenticatable,
         :recoverable, :rememberable, :trackable, :validatable

  # This method overwrites devise's own `send_devise_notification`
  # to capture all email notifications and enqueue it for background
  # processing instead of sending it inline as devise does by
  # default.
  def send_devise_notification(notification, *args)
    Delayed::Job.enqueue(DeviseNotificationJob.new(devise_mailer, notification, self, *args))
  end
end
