FactoryBot.define do
  factory :company_type do |f|
    f.name { Faker::Company.unique.name }
    f.ordering { true }
    f.stock { true }
    f.manufacturing { true }
    f.expenses { true }
  end
end
