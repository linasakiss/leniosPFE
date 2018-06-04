class User < ApplicationRecord
    if Rails.env.production?
        devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :trackable, :validatable, :confirmable, :lockable, :timeoutable
     else
         devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :trackable, :validatable
     end
end
