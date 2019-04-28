FactoryBot.define do
  factory :product do |f|
    f.name { Faker::Name.first_name }
    f.quantity { Faker::Number.digit }
    f.company { FactoryBot.create(:company) }
  end

  factory :invalid_product, class: 'Product' do |f|
    f.name { nil }
    f.quantity { Faker::Number.digit }
    f.company { nil }
  end

  factory :final_product, class: 'Product' do |f|
    f.name { Faker::Name.first_name  }
    f.quantity { Faker::Number.digit }
    f.company { FactoryBot.create(:company) }
    f.is_final_product{ true }
  end
end
