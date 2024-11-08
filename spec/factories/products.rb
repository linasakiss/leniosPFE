FactoryBot.define do
  factory :product do |f|
    f.name { Faker::Name.unique.first_name }
    f.uuid { SecureRandom.uuid }
    f.quantity { 0 }
    f.reference { Faker::Invoice.creditor_reference }
  end

  factory :invalid_product, class: 'Product' do |f|
    f.name { nil }
    f.quantity { 0 }
  end

  factory :final_product, class: 'Product' do |f|
    f.name { Faker::Name.unique.first_name }
    f.quantity { 0 }
    f.stock_min { 200 }
    f.stock_max { 300 }
    f.lead_time { 1 }
    f.is_final_product { true }
    f.reference { Faker::Invoice.creditor_reference }
    f.uuid { SecureRandom.uuid }
  end

  factory :semi_finished, class: 'Product' do |f|
    f.name { Faker::Name.unique.first_name }
    f.quantity { 0 }
    f.is_semi_finished { true }
    f.reference { Faker::Invoice.creditor_reference }
  end

  factory :final_product_with_quantity, class: 'Product' do |f|
    f.name { Faker::Name.unique.first_name }
    f.quantity { 0 }
    f.is_final_product { true }
    f.reference { Faker::Invoice.creditor_reference }
  end

  factory :raw_material, class: 'Product' do |f|
    f.name { Faker::Name.unique.first_name }
    f.quantity { 0 }
    f.is_component { true }
    f.product_category
    f.reference { Faker::Invoice.creditor_reference }
  end

  factory :poduct_with_product_category, parent: :product do |f|
    f.after(:create) do |product|
      product.product_categories << create(:product_category)
    end
  end
end
