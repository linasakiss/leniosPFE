FactoryBot.define do
  factory :downtime_category do |f|
    f.name { Faker::Name.unique.first_name }
    f.area_ids { [FactoryBot.create(:area).id] }
  end
end
