FactoryBot.define do
  factory :batch do |f|
    f.number { Faker::Number.leading_zero_number }
    f.product
    f.supplier
    f.production_date { Time.zone.now }
    f.expiration_date { Faker::Date.forward(days: 20) }
    f.quantity { Faker::Number.digit }
    f.locked_quantity { 0 }
    f.reference { Faker::Invoice.creditor_reference }
  end
end
