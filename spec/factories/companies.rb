FactoryBot.define do
  factory :company do |f|
    f.name { Faker::Company.name }
    f.description { Faker::Company.catch_phrase }
    f.subdomain { Faker::Internet.unique.domain_word }
    f.company_type_id { FactoryBot.create(:company_type).id }
  end
end
