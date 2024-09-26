FactoryBot.define do
  factory :quality_defect_value_type, class: 'QualityDefect' do |f|
    f.name { Faker::Name.unique.name }
    f.quality_defect_type { 'value' }
    f.color { '#000000' }
    f.criteria_type { 1 }
  end

  factory :quality_defect_conformity_type, class: 'QualityDefect' do |f|
    f.name { Faker::Name.unique.name }
    f.quality_defect_type { 'conformity' }
    f.color { '#000000' }
    f.criteria_type { 1 }
  end
end
