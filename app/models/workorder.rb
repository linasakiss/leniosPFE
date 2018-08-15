class Workorder < ApplicationRecord
  belongs_to :company
  belongs_to :order
  belongs_to :product

  validates :quantity, presence: true
  validates :quantity, numericality: { other_than: 0.0 }
end
