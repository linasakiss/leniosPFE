class User < ApplicationRecord
  has_and_belongs_to_many :companies, class_name: 'Company', join_table: 'company_users'
  validates :companies, presence: true
  if Rails.env.production?
    devise :database_authenticatable, :registerable,
           :recoverable, :rememberable, :trackable, :validatable, :confirmable, :lockable, :timeoutable
  else
    devise :database_authenticatable, :registerable,
           :recoverable, :rememberable, :trackable, :validatable
  end
end
