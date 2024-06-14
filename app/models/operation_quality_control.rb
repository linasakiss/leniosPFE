class OperationQualityControl < ApplicationRecord
  validates :unit, inclusion: { in: DEFAULT_UNITS }, if: :quantity_type?
  belongs_to :operation
  belongs_to :quality_defect, optional: true

  private

  def quantity_type?
    frequency_type == '1'
  end
end
