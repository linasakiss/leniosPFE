FactoryBot.define do
  factory :product_category do |f|
    f.name { Faker::Name.unique.first_name }
    f.uuid { SecureRandom.uuid }
  end

  factory :raw_material_product_category, class: 'product_category' do |f|
    f.name { Faker::Name.unique.first_name }
    f.raw_material { true }
  end
end
