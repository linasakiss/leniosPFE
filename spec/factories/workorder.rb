FactoryBot.define do
  factory :workorder do |f|
    association :company
    association :order
    association :product
    f.quantity { Faker::Number.digit }
    f.number { Faker::Number.digit }
    f.status { 0 }
    association :user
    association :machine
    f.internal { Faker::Boolean.boolean }
    f.produced_quantity { Faker::Number.digit }
    f.estimated_finish_datetime { Faker::Date.forward(10) }
    f.planned_finish_datetime { Faker::Date.forward(13) }
    f.planned_start_datetime { Faker::Time.between(from: DateTime.now - 1, to: DateTime.now, format: :default) }
    f.starting_datetime_deadline { Faker::Date.forward(2) }
  end
end
