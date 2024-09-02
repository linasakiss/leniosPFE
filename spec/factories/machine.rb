FactoryBot.define do
  factory :machine do |f|
    f.uuid { SecureRandom.uuid }
    f.reference { Faker::Invoice.creditor_reference }
    f.name { Faker::Name.unique.first_name }
    f.description { Faker::Company.catch_phrase }
    f.connected { true }
    f.settings do
      {
        add_production: true,
        add_downtime: true,
        add_chrono_downtime: true,
        add_downtime_category: true
      }
    end
  end

  factory :machine_with_area do |f|
    f.uuid { SecureRandom.uuid }
    f.reference { Faker::Invoice.creditor_reference }
    f.name { Faker::Name.unique.first_name }
    f.description { Faker::Company.catch_phrase }
    f.area
  end
end
