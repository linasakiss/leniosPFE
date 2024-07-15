FactoryBot.define do
  factory :printer do |f|
    f.name { Faker::Name.unique.first_name }
    f.url { Faker::Internet.url }
    printed_by_type { 'Machine' }
    printed_by_id { create(:machine).id }
  end

  factory :printer_warehouse, class: 'Printer' do |f|
    f.name { Faker::Name.unique.first_name }
    f.url { Faker::Internet.url }
    printed_by_type { 'Warehouse' }
    printed_by_id { create(:warehouse).id }
  end
end
