class Adminuser < ApplicationRecord
  has_one_attached :avatar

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

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('firstname ilike :search OR lastname ilike :search OR email ilike :search', search: "%#{params[:search].strip}%")
    end

    result
  end
end
