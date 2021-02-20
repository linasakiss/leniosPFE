FactoryBot.define do
  factory :inventory do |f|
    f.date { Faker::Date.forward(10) }
    f.number { Faker::Number.digit }
    f.user_id { FactoryBot.create(:user).id }
    f.warehouse_id { FactoryBot.create(:warehouse).id }
  end
end
