class QualityDefect < ApplicationRecord
  validates :name, presence: true
  validates :quality_defect_type, presence: true
  validates :color, presence: true

  has_many :operation_quality_controls, dependent: :destroy
  has_many :quality_checks, dependent: :destroy

  enum quality_defect_types: { value: 0, conformity: 1 }

  def checks_count
    quality_checks.count
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    result = result.where('name ILIKE :search ', search: "%#{params[:search].strip}%") if params[:search].present?

    result
  end

  def self.filtered_with_quality_checks(params)
    joins(:quality_checks).merge(QualityCheck.filtred_params(params).where(checkable_type: 'Workorder')).distinct
  end
end
