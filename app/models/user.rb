class User < ApplicationRecord
  rolify
  include WithUUID
  #rolify

  belongs_to :company, optional: true

  # has_many :user_portals, primary_key: :uuid, foreign_key: :user_uuid, inverse_of: :portal_users, dependent: :destroy, class_name: 'Portal'
  has_and_belongs_to_many :companies, class_name: 'Company', join_table: 'company_users'
  has_many :transactions, dependent: :nullify
  has_many :productions, dependent: :nullify
  has_one_attached :avatar

  validates :email, presence: true

  scope :active, -> { where(pending: false) }
  scope :pending, -> { where(pending: true) }

  after_commit :assign_default_role, on: :create

  if Rails.env.production?
    devise :database_authenticatable, :registerable,
           :recoverable, :rememberable, :trackable, :validatable, :lockable
  else
    devise :database_authenticatable, :registerable,
           :recoverable, :rememberable, :trackable, :validatable
  end

  def full_name
    "#{firstname} #{lastname}"
  end

  def assign_default_role
    add_role(:administrator) if User.all.count == 1
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
			result = result.where('firstname ilike :search OR lastname ilike :search OR email ilike :search', search: "%#{params[:search].strip}%")
    end

    result
  end
  # This method overwrites devise's own `send_devise_notification`
  # to capture all email notifications and enqueue it for background
  # processing instead of sending it inline as devise does by
  # default.
  def send_devise_notification(notification, *args)
    Delayed::Job.enqueue(DeviseNotificationJob.new(devise_mailer, notification, self, *args))
  end
end
