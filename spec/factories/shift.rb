FactoryBot.define do
  factory :shift do |f|
    f.name { Faker::Name.unique.name }
    f.from { '2023-11-09 00:00:00.966037839' }
    f.to { '2023-11-09 23:59:00.966037839' }
  end
end
