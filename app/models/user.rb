class User < ApplicationRecord
  include WithUUID
  include Storext.model

  scope :undeleted_user, -> { where(deleted: false) }
  scope :deleted_user, -> { where(deleted: true) }

  store :preferences, coder: JSON

  rolify

  belongs_to :company, optional: true

  # has_many :user_portals, primary_key: :uuid, foreign_key: :user_uuid, inverse_of: :portal_users, dependent: :destroy, class_name: 'Portal'
  has_and_belongs_to_many :companies, class_name: 'Company', join_table: 'company_users'
  has_many :transactions, as: :transactorable, dependent: :nullify
  has_many :orders, as: :ordered_by, dependent: :nullify
  has_many :productions, dependent: :nullify
  has_many :apps, dependent: :nullify

  has_one_attached :avatar

  # Portal Associations
  has_many :portal_users, foreign_key: :user_uuid, primary_key: :uuid, dependent: :destroy
  has_many :quality_checks, dependent: :nullify

  validates :email, presence: true

  has_paper_trail

  scope :active, -> { where(pending: false, password_changed: true) }
  scope :pending, -> { where(pending: true) }

  scope :production_operators, -> { with_any_role(:production, :production_admin) }
  scope :order_operators, -> { with_any_role(:order, :orders_admin) }

  after_commit :assign_default_role, on: :create
  before_create :assign_company

  if ENV.fetch('DEVISE_LOCKABLE_ENABLED', 'false') == 'true'
    devise :database_authenticatable, :registerable,
           :recoverable, :rememberable, :trackable, :validatable
  else
    devise :database_authenticatable, :registerable,
           :recoverable, :rememberable, :trackable, :validatable, :lockable
  end

  store_attributes :preferences do
    language String, default: 'en'
    production_board_display String, default: 'board'
  end

  def self.produced_quantity_per_user(company, params)
    where.not(id: company.reports_excluded_user_ids.map(&:to_i)).with_any_role(:production, :production_admin).each_with_object({}) do |user, hash|
      hash[user.full_name] = user.productions.includes(:product).where(products: { is_final_product: true }).filtred_params(params).sum(:quantity)
    end
  end

  def active?
    !pending && password_changed
  end

  def assign_company
    self.company = Company.find_by(subdomain: Apartment::Tenant.current)
  end

  def full_name
    "#{firstname} #{lastname}"
  end

  def assign_default_role
    if User.count == 1 || User.active.count.zero?
      add_role(:administrator)
    else
      add_role(:supply) if company.company_type.customer?
    end
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('firstname ilike :search OR lastname ilike :search OR email ilike :search', search: "%#{params[:search].strip}%")
    end
    result = result.where(id: params[:user_id]) if params[:user_id]

    result
  end

  # !SECURITY! This method is the main security Flow for a new user in a company
  # This user was invited by a supplier company via a Portal
  # the first user that changes his password will become `active` and will be automatically administrator
  # in this case, all other invited users will be set to pending, until they are accepted by an administrator
  def change_password_flow(password_params)
    ActiveRecord::Base.transaction do
      update!(password_params.merge(password_changed: true))
      if User.active.count == 1
        add_role(:administrator)
        User.where.not(id: id).find_each do |user|
          user.remove_role(:administrator)
          user.update(pending: true)
        end
      end
    end
  end

  # This method overwrites devise's own `send_devise_notification`
  # to capture all email notifications and enqueue it for background
  # processing instead of sending it inline as devise does by
  # default.
  def send_devise_notification(notification, *args)
    Delayed::Job.enqueue(DeviseNotificationJob.new(devise_mailer, notification, self, *args))
  end

  def notify_admins_about_pending_user
    return unless pending

    administrators = User.with_role(:administrator)
    administrators.each do |administrator|
      Delayed::Job.enqueue(Notify::PendingUserJob.new(id, administrator.id))
    end
  end

  def active_for_authentication?
    super && !deleted
  end

  def soft_delete
    update(deleted: true)
    update(firstname: "#{firstname} (#{I18n.t('activerecord.attributes.user.user_deleted')})")
  end
end
