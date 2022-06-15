FactoryBot.define do
  factory :downtime do |f|
    f.downtime_issue
    f.duration { Faker::Number.positive.round(2) }
    f.end_datetime { Time.zone.now }
    f.note { 'note' }
    f.machine
    f.user
  end
end
