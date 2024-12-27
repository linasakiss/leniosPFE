class OperationQualityControl < ApplicationRecord
  validates :unit, inclusion: { in: DEFAULT_UNITS }, if: :quantity_type?
  belongs_to :operation
  belongs_to :quality_defect, optional: true

  CONTROL_TYPES = {
    auto_control: 0,
    quality_agent: 1
  }.freeze

  def control_type?(type)
    control_type.include?(CONTROL_TYPES[type])
  end

  private

  def quantity_type?
    frequency_type == '1'
  end
end
