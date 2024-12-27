FactoryBot.define do
  factory :operation_quality_control_value, class: 'OperationQualityControl' do |f|
    f.operation
    f.association :quality_defect, factory: :quality_defect_value_type
    f.v_min { 10 }
    f.v_max { 100 }
    f.frequency_type { '1' }
    f.quantity { 10 }
    f.unit { 'kg' }
    f.sample_quantity { 5 }
    f.control_type { [0, 1] }
  end

  factory :operation_quality_control_conformity, class: 'OperationQualityControl' do |f|
    f.operation
    f.association :quality_defect, factory: :quality_defect_conformity_type
    f.frequency_type { '2' }
    f.duration { 2 }
    f.sample_quantity { 6 }
    f.control_type { [0, 1] }
  end
end
