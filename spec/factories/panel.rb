FactoryBot.define do
  factory :panel do |f|
    f.title { Faker::Name.unique.first_name }
    f.css_class { 'col-span-6' }
    association :dashboard, factory: :dashboard
    f.path { Panel.bi_report_paths.sample }
  end
end
