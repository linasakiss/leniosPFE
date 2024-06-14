FactoryBot.define do
  factory :operation_quality_control_value, class: 'OperationQualityControl' do |f|
    f.operation
    f.association :quality_defect
    f.v_min { 10 }
    f.v_max { 100 }
    f.frequency_type { 'Quantité' }
    f.quantity { 10 }
    f.unit { 'kg' }
    f.sample_quantity { 5 }
  end

  factory :operation_quality_control_conformity, class: 'OperationQualityControl' do |f|
    f.operation
    f.association :quality_defect
    f.frequency_type { 'Temps' }
    f.duration { 2 }
    f.sample_quantity { 5 }
  end
end
