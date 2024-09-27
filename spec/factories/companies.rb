FactoryBot.define do
  factory :company do |f|
    f.name { Faker::Company.name }
    f.description { Faker::Company.catch_phrase }
    f.subdomain { Faker::Internet.unique.domain_word }
    f.company_type_id { FactoryBot.create(:company_type).id }
    f.manufacturing_smart_planner_feature { true }
    f.manufacturing_operator_view_feature { true }
    f.tracaebility_feature { true }
    f.workorder_iteration_feature { true }
    f.operator_view_increment_feature { true }
    f.production_report_validation_feature { true }
    f.default_currency { 'EUR' }
  end
end
