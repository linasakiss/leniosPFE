class OperationAssociation < ApplicationRecord
  belongs_to :operation
  belongs_to :product
  validates :unit, inclusion: { in: DEFAULT_UNITS }
  validates :operation_id, uniqueness: { scope: :product_id, message: I18n.t('errors.messages.operation_association_unique') }
end
