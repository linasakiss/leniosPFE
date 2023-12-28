FactoryBot.define do
  factory :dashboard_panel do |f|
    f.title { Faker::Name.unique.first_name }
    f.css_class { 'col-span-6' }
    f.path { DashboardPanel.machine_panel_paths.sample }
  end
end
