FactoryBot.define do
  factory :area do |f|
    f.name { Faker::Name.name }
  end
end
