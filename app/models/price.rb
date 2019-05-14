class Price < ApplicationRecord
  belongs_to :product

  # enum price_type: { buy: 0, sell: 1 }
end
