class Formula < ApplicationRecord
  FORMULA_TYPES = %w[Productivity Quantity Performance Quality Energy Ooe Validation Transaction_Quantity GlobalWasteQuantity ConsumedArticleQuantity ConsumedArticleScrapRate ConsumedArticleLossRate CategoryConsumedArticleLossRate CategoryConsumedArticleWasteRate].freeze

  validates :formula_type, presence: true
  validates :formula, presence: true
  validates :formula_type, inclusion: { in: FORMULA_TYPES }
end
