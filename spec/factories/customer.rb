FactoryBot.define do
  factory :customer do |f|
    f.reference { Faker::Invoice.creditor_reference }
    f.name { Faker::Company.unique.name }
    f.contact_name { Faker::Name.unique.first_name }
    f.telephone { Faker::PhoneNumber.phone_number }
    f.email { Faker::Internet.email }
    f.note { Faker::Company.catch_phrase }
  end
end
