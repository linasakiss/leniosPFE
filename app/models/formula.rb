class Formula < ApplicationRecord
  FORMULA_TYPES = %w[Productivity Quantity Performance Quality Energy Ooe].freeze

  validates :formula_type, presence: true
  validates :formula, presence: true
  validates :formula_type, inclusion: { in: FORMULA_TYPES }
end
