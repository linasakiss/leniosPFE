FactoryBot.define do
  factory :app do |f|
    association :user
    f.name { Faker::Name.name }
  end
end
