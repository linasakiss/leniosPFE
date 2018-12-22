class Warehouse < ApplicationRecord
  has_many :transactions, dependent: :destroy
  has_many :delivery_notes, dependent: :destroy
  has_many :warehouses_products, dependent: :destroy
  belongs_to :company
  validates :name, presence: true
  has_many :products, through: :warehouses_products
end
