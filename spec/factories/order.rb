FactoryBot.define do
  factory :order do |f|
    f.number { Faker::Number.number(digits: 5) }
    f.uuid { SecureRandom.uuid }
    f.reference { Faker::Invoice.creditor_reference }
    f.customer { FactoryBot.create(:customer) }
    f.step { 0 }
    f.duedate { Faker::Date.forward(days: 10) }
    f.priority { Faker::Number.digit }
    f.note { Faker::Company.catch_phrase }
    f.color { Faker::Color.color_name }
    f.custom_properties { { 'export_to' => 'Germany' } }
  end
end
