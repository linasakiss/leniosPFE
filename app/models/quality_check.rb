class QualityCheck < ApplicationRecord
  belongs_to :quality_defect
  belongs_to :operation
  belongs_to :workorder
  belongs_to :product
  belongs_to :machine
  belongs_to :user
  belongs_to :production, optional: true
end
