FactoryBot.define do
    factory :machine do |f|
    f.name { Faker::Name.first_name}
    f.description { Faker::Company.catch_phrase }
    f.company_id { FactoryBot.create(:company).id}
    end
end