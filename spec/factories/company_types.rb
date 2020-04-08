FactoryBot.define do
  factory :company_type do |f|
    f.name { Faker::Company.unique.name }
    f.ordering { true }
    f.stock { true }
    f.manufacturing { true }
    f.expenses { true }
  end

  factory :company_type_public, class: 'CompanyType' do |f|
    f.name { "customer" }
    f.ordering { false }
    f.stock { false }
    f.manufacturing { false }
    f.expenses { false }
  end
end
