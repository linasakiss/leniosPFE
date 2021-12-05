FactoryBot.define do
  factory :operations_machine do |f|
    f.operation
    f.machine
    f.batch_size { 1000 }
    f.batch_duration { 1 }
  end
end
