FactoryBot.define do
  factory :operation, class: 'Operation' do |f|
    f.association :bom, factory: :bom
    f.name { Faker::Name.first_name }
    f.operation_type { 0 }
    f.step { 0 }
    f.product
  end
  factory :operation_quality, class: 'Operation' do |f|
    f.association :bom, factory: :bom
    f.name { Faker::Name.first_name }
    f.operation_type { 2 }
    f.step { 1 }
    f.product
  end
end
