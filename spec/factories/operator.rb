FactoryBot.define do
  factory :operator do |f|
    f.full_name { Faker::Name.first_name }
    f.association :function, factory: :function
    f.number { Faker::Number.number(digits: 5) }
    f.hourly_labor_cost { Faker::Number.number(digits: 3) }
  end
end
