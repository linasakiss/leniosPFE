class Machine < ApplicationRecord
  include WithUUID

  belongs_to :company, optional: true
  has_many :workorders, dependent: :nullify
  has_many :productions, dependent: :nullify

  validates :name, presence: true
end
