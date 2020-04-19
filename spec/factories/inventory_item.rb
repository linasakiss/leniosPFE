FactoryBot.define do
  factory :inventory_item do |f|
    f.quantity { Faker::Number.positive.round(0) }
    f.product_id { FactoryBot.create(:product).id }
  end
end
