FactoryBot.define do
  factory :team_resource do |_f|
    association :function
    number { Faker::Number.positive.round(0) }
    association :team
  end
end
