class Packaging < ApplicationRecord
  belongs_to :product
  PACKAGING_TYPE = %w[Single Group].freeze
  validates :name, presence: true
  validates :quantity, presence: true
end
