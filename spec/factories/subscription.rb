FactoryBot.define do
  factory :subscription do |f|
    f.start_date { Faker::Time.between(from: DateTime.now - 1, to: DateTime.now, format: :default) }
    f.end_date { Time.zone.now }
    f.state { 'paid' }
    f.total_price { '0' }
    association :subscription_type
    association :company
  end
end
