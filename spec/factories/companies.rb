FactoryBot.define do
  factory :company do |f|
    f.name { Faker::Company.name }
    f.description { Faker::Company.catch_phrase }
    f.subdomain { Faker::Internet.domain_word }
  end
end
