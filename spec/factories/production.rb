FactoryBot.define do
  factory :production do |f|
    f.quantity { Faker::Number.positive.round(0) }
    f.duration { Faker::Number.positive.round(2) }
    f.product_id { FactoryBot.create(:product).id }
    f.user_id { FactoryBot.create(:user).id }
    f.reference { Faker::Invoice.creditor_reference }
    f.machine
    f.order
    f.date { Time.zone.now }
    f.defective_quantity { Faker::Number.positive.round(0) }
  end
end
