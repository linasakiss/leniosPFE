FactoryBot.define do
  factory :company_type do |f|
    f.name { Faker::Company.unique.name }
    f.ordering { true }
    f.stock { true }
    f.manufacturing { true }
    f.expenses { true }
    f.portals { true }
    f.supply { true }
  end

  factory :company_type_public, class: 'CompanyType' do |f|
    f.name { 'customer' }
    f.ordering { false }
    f.stock { false }
    f.manufacturing { false }
    f.expenses { false }
    f.portals { false }
    f.supply { true }
  end

  factory :company_type_education, class: 'CompanyType' do |f|
    f.name { 'education' }
    f.ordering { true }
    f.stock { true }
    f.manufacturing { false }
    f.expenses { true }
    f.portals { true }
    f.supply { true }
  end
end
