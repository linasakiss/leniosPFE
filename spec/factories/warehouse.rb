FactoryBot.define do
  factory :warehouse do |f|
    f.name { Faker::Name.first_name }
    f.description { Faker::Company.catch_phrase }
    f.reference { Faker::Invoice.creditor_reference }
  end
end
