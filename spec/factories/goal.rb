FactoryBot.define do
  factory :goal do |goal|
    goal.goalable { |a| a.association(:product_category) }
    goal.goal_type { 0 }
    goal.name { Faker::Name.first_name }
    goal.goal_timeframe { 2 }
    goal.month { Time.zone.now.month }
    goal.year { Time.zone.now.year }
    goal.target { Faker::Number.positive.round(0) }
  end
end
