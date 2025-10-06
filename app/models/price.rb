class Price < ApplicationRecord
  include Storext.model

  store :data, coder: JSON

  belongs_to :product
  belongs_to :source, polymorphic: true, optional: true
  belongs_to :supplier, optional: true
  before_create :update_min_sell_price

  # enum price_type: { buy: 0, sell: 1 }

  store_attributes :data do
    min_sell_price Float, default: 0.0
  end

  def update_min_sell_price
    return if price_type.to_i.zero? || min_sell_price.positive?

    self.min_sell_price = product.min_sell_price(Time.zone.now)
  end
end
