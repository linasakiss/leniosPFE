FactoryBot.define do
  factory :custom_property do |custom_property|
    custom_property.label { 'test' }
    custom_property.required { false }
    custom_property.related_model { model }
  end
end
