FactoryBot.define do
  factory :shift do |f|
    f.name { Faker::Name.unique.name }
    f.from { Time.zone.today.beginning_of_day }
    f.to { Time.zone.today.end_of_day }
  end
end
