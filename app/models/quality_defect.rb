class QualityDefect < ApplicationRecord
  validates :name, presence: true, uniqueness: true
  validates :quality_defect_type, presence: true
  validates :color, presence: true

  has_many :operation_quality_controls, dependent: :destroy
  has_many :quality_checks, dependent: :destroy

  enum quality_defect_types: { value: 0, conformity: 1 }
  enum criteria_type: { stock: 0, production: 1 }

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self
    result = result.where('name ILIKE :search ', search: "%#{params[:search].strip}%") if params[:search].present?

    result
  end

  def calculate_quality_checks_with_filtered_checks(filtered_checks, checkable_type)
    relevant_checks = filtered_checks.where(quality_defect_id: id).where.not(production_id: nil)

    conform_checks = relevant_checks.where(checkable_type: checkable_type, conform: true).count
    non_conform_checks = relevant_checks.where(checkable_type: checkable_type, conform: false).count

    relevant_checks.where.not(value: nil).find_each do |qc|
      quality_operation = Operation.where(operation_type: 'quality_control', bom_id: qc.production.bom_id, step: 0).first
      quality_operation ||= Operation.where(operation_type: 'quality_control', production_operation_id: qc.production.operation_id).first
      operation_quality_controls = OperationQualityControl.where(operation_id: quality_operation&.id, quality_defect_id: qc.quality_defect_id)

      operation_quality_controls.each do |oqc|
        if qc.value >= oqc.v_min && qc.value <= oqc.v_max
          conform_checks += 1
        else
          non_conform_checks += 1
        end
      end
    end

    total_checks = relevant_checks.count
    non_conformity_rate = total_checks.positive? ? (non_conform_checks.to_f * 100 / total_checks.to_f).round(2) : 0

    {
      total_checks: total_checks,
      conform_checks: conform_checks,
      non_conform_checks: non_conform_checks,
      non_conformity_rate: non_conformity_rate
    }
  end
end
