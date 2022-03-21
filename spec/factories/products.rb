FactoryBot.define do
  factory :product do |f|
    f.name { Faker::Name.unique.first_name }
    f.quantity { Faker::Number.digit }
    f.reference { Faker::Barcode.unique.ean }
  end

  factory :invalid_product, class: 'Product' do |f|
    f.name { nil }
    f.quantity { Faker::Number.digit }
  end

  factory :final_product, class: 'Product' do |f|
    f.name { Faker::Name.unique.first_name }
    f.quantity { 0 }
    f.is_final_product { true }
    f.reference { Faker::Barcode.unique.ean }
  end

  factory :semi_finished, class: 'Product' do |f|
    f.name { Faker::Name.unique.first_name }
    f.quantity { 0 }
    f.is_semi_finished { true }
    f.reference { Faker::Barcode.unique.ean }
  end

  factory :final_product_with_quantity, class: 'Product' do |f|
    f.name { Faker::Name.unique.first_name }
    f.quantity { Faker::Number.digit }
    f.is_final_product { true }
    f.reference { Faker::Barcode.unique.ean }
  end
  factory :raw_material, class: 'Product' do |f|
    f.name { Faker::Name.unique.first_name }
    f.quantity { Faker::Number.digit }
    f.is_component { true }
    f.product_category
    f.reference { Faker::Barcode.unique.ean }
  end
end
