FactoryBot.define do
  factory :machine do |f|
    f.uuid { SecureRandom.uuid }
    f.reference { Faker::Invoice.creditor_reference }
    f.name { Faker::Name.first_name }
    f.description { Faker::Company.catch_phrase }
  end
end
