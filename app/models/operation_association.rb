class OperationAssociation < ApplicationRecord
  belongs_to :operation
  belongs_to :product
  validates :unit, inclusion: { in: DEFAULT_UNITS }
end
