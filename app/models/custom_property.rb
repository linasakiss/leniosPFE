class CustomProperty < ApplicationRecord
  include RailsSortable::Model

  set_sortable :sort, without_updating_timestamps: true

  validates :label, :field_type, :related_model, presence: true
  validates :label, uniqueness: true

  CUSTOM_PROPERTY_TYPES = [nil, 'integer', 'float', 'string', 'text_area', 'datetime', 'boolean'].freeze
  RELATED_MODELS = %w[Order Product Production OperationsMachine Operator_Allocation Transaction Batch Association ConsumedArticle].freeze

  scope :ordered_by_position, -> { order(:sort, :created_at) }

  before_create :update_internal_name
  after_save :update_area_settings, if: :related_to_production?

  def related_to_production?
    related_model == 'Production'
  end

  def update_area_settings
    Area.all.find_each do |area|
      area.settings[internal_name] = true
      area.save
    end
  end

  enum field_type: {
    string: 0,
    integer: 1,
    float: 3,
    boolean: 4,
    datetime: 5,
    text_area: 6
  }

  def update_internal_name
    self.internal_name = label.downcase.parameterize(separator: '_')
  end
end
