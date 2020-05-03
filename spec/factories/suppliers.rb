FactoryBot.define do
  factory :supplier do |f|
    f.name { Faker::Name.unique.first_name }
    f.contact_name { Faker::Name.unique.first_name }
    f.telephone { Faker::PhoneNumber.phone_number }
    f.email { Faker::Internet.email }
  end
end
