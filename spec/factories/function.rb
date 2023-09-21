FactoryBot.define do
  factory :function do |f|
    f.name { Faker::Name.name }
    f.reference { Faker::Name.name }
  end
end
