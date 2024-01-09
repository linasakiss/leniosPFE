FactoryBot.define do
  factory :consumed_article do |f|
    f.quantity { Faker::Number.positive.round(0) }
    f.reference { Faker::Invoice.creditor_reference }
    f.unit { 'kg' }
    association :product, factory: :product
    association :production, factory: :production
    f.scrap_rate { 10 }
  end
end
