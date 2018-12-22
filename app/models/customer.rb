class Customer < ApplicationRecord
  belongs_to :company
  has_many :orders, dependent: :nullify
  validates :name, presence: true
end
