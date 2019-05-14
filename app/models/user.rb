class User < ApplicationRecord
  include WithUUID

  has_and_belongs_to_many :companies, class_name: 'Company', join_table: 'company_users'
  has_many :transactions, dependent: :nullify
  has_many :productions, dependent: :nullify
  validates :email, presence: true

  if Rails.env.production?
    devise :database_authenticatable, :registerable,
           :recoverable, :rememberable, :trackable, :validatable, :lockable
  else
    devise :database_authenticatable, :registerable,
           :recoverable, :rememberable, :trackable, :validatable
  end
end
