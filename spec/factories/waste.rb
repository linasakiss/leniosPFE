FactoryBot.define do
  factory :waste do |f|
    f.product_id { FactoryBot.create(:product).id }
    f.production_id { FactoryBot.create(:production).id }
    f.quantity { Faker::Number.digit }
    #   f.unit { pcs }
  end
end
