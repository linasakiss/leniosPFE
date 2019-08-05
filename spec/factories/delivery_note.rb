FactoryBot.define do
  factory :delivery_note do |f|
    f.number { Faker::Number.digit }
    f.company_id { FactoryBot.create(:company).id }
    f.warehouse_id { FactoryBot.create(:warehouse).id }
    f.order_id { FactoryBot.create(:order).id }
    f.note { Faker::Company.catch_phrase }
    f.duedate { Faker::Time.now }
  end
end
