class Machine < ApplicationRecord
  belongs_to :company
  has_many :productions,  dependent: :nullify
  validates :company_id, presence: true
  validates :name, presence: true
end
