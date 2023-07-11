class CustomProperty < ApplicationRecord
  validates :label, :field_type, :related_model, presence: true
  validates :label, uniqueness: true

  before_create :update_internal_name

  RELATED_MODELS = [''] + %w[Order Product Production OperationsMachine].freeze

  enum field_type: {
    string: 0,
    integer: 1,
    float: 3,
    boolean: 4
  }

  RELATED_MODELS = [nil, 'Order', 'Product', 'Production', 'OperatorAllocation'].freeze

  def update_internal_name
    self.internal_name = label.downcase.parameterize(separator: '_')
  end
end
