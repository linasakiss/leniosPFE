class Price < ApplicationRecord
  belongs_to :product
  belongs_to :source, polymorphic: true, optional: true

  # enum price_type: { buy: 0, sell: 1 }
end
