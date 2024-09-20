FactoryBot.define do
  factory :batch_group do |f|
    f.number { Faker::Number.leading_zero_number }
    f.product
    f.supplier
    f.batches { [create(:batch)] }
    f.uuid { SecureRandom.uuid }
    f.code { '002' }
    f.date { Time.zone.now }
    f.production_date { Time.zone.now }
    f.expiration_date { Faker::Date.forward(days: 20) }
    f.quantity { Faker::Number.digit }
    f.locked_quantity { 0 }
  end
end
