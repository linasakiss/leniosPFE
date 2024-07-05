FactoryBot.define do
  factory :scale do |f|
    f.name { Faker::Name.unique.first_name }
    f.url { 'https://faas-fra1-afec6ce7.doserverless.co/api/v1/web/fn-15b50ead-fd78-4feb-a437-8f8bda290039/default/scale_check' }
    f.machine_id { FactoryBot.create(:machine).id }
  end
end
