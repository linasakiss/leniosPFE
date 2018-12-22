class Machine < ApplicationRecord
  belongs_to :company

  has_many :workorders, dependent: :nullify
  has_many :productions,  dependent: :nullify
  validates :company_id, presence: true
  validates :name, presence: true
end
