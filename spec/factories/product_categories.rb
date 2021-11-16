FactoryBot.define do
  factory :product_category do |f|
    f.name { Faker::Name.unique.first_name }
    f.uuid { SecureRandom.uuid }
  end
end
