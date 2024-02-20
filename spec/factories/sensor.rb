FactoryBot.define do
  factory :sensor do |f|
    f.name { Faker::Name.unique.name }
    f.machine_id { FactoryBot.create(:machine).id }
    f.reference { SecureRandom.uuid }
    f.type { 'Sensor' }
    f.sensor_type { 'Sensor' }
    f.status { 'general' }
  end
end
