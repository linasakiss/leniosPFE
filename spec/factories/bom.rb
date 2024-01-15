FactoryBot.define do
  factory :bom do |f|
    f.association :product, factory: :product
    f.name { Faker::Name.unique.first_name }
    f.reference { Faker::Invoice.creditor_reference }
  end
end
