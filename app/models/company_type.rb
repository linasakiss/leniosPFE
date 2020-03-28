class CompanyType < ApplicationRecord
  has_many :companies, dependent: :nullify
  validates :name, presence: true

  def customer?
    name == 'customer'
  end
end
