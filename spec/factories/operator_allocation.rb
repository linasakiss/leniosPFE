FactoryBot.define do
  factory :operator_allocation do |f|
    f.absent { false }
    f.from { Time.zone.now }
    f.to { Time.zone.now + 1.hour }
    association :shift
    association :function
    association :operator
  end
end
