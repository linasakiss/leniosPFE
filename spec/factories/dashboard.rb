FactoryBot.define do
  factory :dashboard do |f|
    f.name { Faker::Name.unique.first_name }
  end
end
