class DemandLineItemSerializer < ActiveModel::Serializer
  attributes :product_id, :quantity, :unit_sell_price
end
