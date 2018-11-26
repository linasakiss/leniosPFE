class User < ApplicationRecord
  has_and_belongs_to_many :companies, class_name: 'Company', join_table: 'company_users'
  has_many :transactions, dependent: :nullify
  has_many :productions, dependent: :nullify

  after_create :notifiy_about_new_user

  if Rails.env.production?
    devise :database_authenticatable, :registerable,
           :recoverable, :rememberable, :trackable, :validatable, :lockable
  else
    devise :database_authenticatable, :registerable,
           :recoverable, :rememberable, :trackable, :validatable
  end


  def notifiy_about_new_user
    Firebase::Notifer.new.notify_company(self.company.subdomain, 'Vous avez un nouveaux utilisateur', 'Dites bonjour a')
  end
end
