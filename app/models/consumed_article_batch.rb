class ConsumedArticleBatch < ApplicationRecord
  belongs_to :consumed_article
  belongs_to :batch

  validates :quantity, presence: true, numericality: { greater_than: 0 }
end
