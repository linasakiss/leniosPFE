FactoryBot.define do
    factory :downtime_issue do |f|
      f.name { Faker::Name.first_name }
    end
  end
  