FactoryBot.define do
  factory :team do |f|
    f.name { Faker::Name.unique.first_name }
    association :shift
    association :area
  end
end
