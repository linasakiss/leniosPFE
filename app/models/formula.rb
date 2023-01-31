class Formula < ApplicationRecord
  validates :formula_type, presence: true
  validates :formula, presence: true
end
