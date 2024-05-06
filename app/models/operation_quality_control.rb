class OperationQualityControl < ApplicationRecord
  validates :unit, inclusion: { in: DEFAULT_UNITS }

  belongs_to :operation
  belongs_to :quality_defect, optional: true
end
