class Price < ApplicationRecord
  belongs_to :product

  enum price_type: %w[buy sell]
end
