FactoryBot.define do
  factory :quality_defect do |f|
    f.name { Faker::Name.unique.name }
    f.quality_defect_type { 'valeur' }
    f.color { '#000000' }
  end
end
