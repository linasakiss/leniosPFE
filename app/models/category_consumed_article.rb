class CategoryConsumedArticle < ApplicationRecord
  belongs_to :production
  belongs_to :product_category

  validates :product_category_id, :production_id, presence: true
  validates :quantity, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
end
