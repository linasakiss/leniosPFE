FactoryBot.define do
  factory :scale do |f|
    f.name { Faker::Name.unique.first_name }
    f.url { 'http://127.0.0.1:9887' }
    f.machine_id { FactoryBot.create(:machine).id }
  end
end
