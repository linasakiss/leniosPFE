FactoryBot.define do
    factory :customer do |f|
        f.name { Faker::Name.first_name }
        f.contact_name { Faker::Name.first_name }
        f.telephone { Faker::PhoneNumber.phone_number }
        f.email { Faker::Internet.email}
        f.company { FactoryBot.create(:company) }
        f.note { Faker::Company.catch_phrase }
    end
end
