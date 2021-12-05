FactoryBot.define do
  factory :operation do |f|
    f.name { Faker::Name.first_name }
    f.operation_type { 0 }
    f.step { 0 }
    f.product
  end
end
