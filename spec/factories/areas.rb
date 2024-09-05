FactoryBot.define do
  factory :area do |f|
    f.name { Faker::Name.name }
    f.machine_ids { FactoryBot.create(:machine).id }
  end
end
