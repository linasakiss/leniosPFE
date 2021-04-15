FactoryBot.define do
  factory :production do |f|
    f.quantity { Faker::Number.positive.round(0) }
    f.duration { Faker::Number.positive }
    f.product_id { FactoryBot.create(:product).id }
    f.user_id { FactoryBot.create(:user).id }
    f.order_id { FactoryBot.create(:order).id }
    f.date { Faker::Date.forward(days: 10) }
  end
end
