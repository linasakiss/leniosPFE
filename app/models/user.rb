class User < ApplicationRecord
  rolify
  include WithUUID
  rolify

  has_and_belongs_to_many :companies, class_name: 'Company', join_table: 'company_users'
  has_many :transactions, dependent: :nullify
  has_many :productions, dependent: :nullify
  has_one_attached :avatar

  validates :email, presence: true

  after_create :assign_default_role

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
end
