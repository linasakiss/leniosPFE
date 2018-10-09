class CompanyType < ApplicationRecord
  has_many :companies
  validates :name, presence: true
end
