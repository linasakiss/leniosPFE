FactoryBot.define do
  factory :association do |f|
    f.association :bom, factory: :bom
    f.component_id { FactoryBot.create(:raw_material).id }
    f.final_product_id { FactoryBot.create(:final_product).id }
    f.proportion { Faker::Number.decimal }
    f.wastable { true }
    f.scrapable { false }
    f.variable_consumption { false }
    f.unit { 'pcs' }
    f.association :order
  end
end
