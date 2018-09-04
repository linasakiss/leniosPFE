class Production < ApplicationRecord
  belongs_to :product
  belongs_to :user
  belongs_to :company
  belongs_to :order, optional: true
  belongs_to :machine, optional: true

  validates :quantity, presence: true

end
