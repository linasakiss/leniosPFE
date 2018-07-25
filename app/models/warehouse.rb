class Warehouse < ApplicationRecord
  has_many :transactions, dependent: :destroy
  belongs_to :company
end
