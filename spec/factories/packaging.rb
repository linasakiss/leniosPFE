FactoryBot.define do
  factory :packaging do |f|
    f.name { Faker::Name.unique.first_name }
    f.quantity { Faker::Number.digit }
    association :product, factory: :product
  end
end
