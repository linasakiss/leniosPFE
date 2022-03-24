FactoryBot.define do
  factory :order do |f|
    f.number { Faker::Number.leading_zero_number }
    f.customer { FactoryBot.create(:customer) }
    f.step { 0 }
    f.duedate { Faker::Date.forward(days: 10) }
    f.priority { Faker::Number.digit }
    f.note { Faker::Company.catch_phrase }
    f.color { Faker::Color.color_name }
  end
end
