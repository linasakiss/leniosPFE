FactoryBot.define do
  factory :association do |f|
    f.association :bom, factory: :bom
    f.component_id { FactoryBot.create(:component).id }
    f.final_product_id { FactoryBot.create(:final_product).id }
    f.proportion { Faker::Number.decimal }
    f.wastable { true }
    f.variable_consumption { false }
    f.unit { 'pcs' }
  end
end
