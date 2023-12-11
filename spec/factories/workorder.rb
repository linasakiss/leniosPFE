FactoryBot.define do
  factory :workorder do |f|
    association :order
    association :product
    f.quantity { Faker::Number.positive.round }
    f.number { Faker::Number.digit }
    f.status { 0 }
    f.reference { Faker::Invoice.creditor_reference }
    association :user
    association :machine
    f.internal { Faker::Boolean.boolean }
    f.produced_quantity { 0 }
    f.estimated_finish_datetime { Faker::Date.forward(days: 10) }
    f.planned_finish_datetime { Faker::Date.forward(days: 12) }
    f.planned_start_datetime { Faker::Time.between(from: DateTime.now - 1, to: DateTime.now, format: :default) }
    f.starting_datetime_deadline { Faker::Date.forward(days: 2) }
  end
end
