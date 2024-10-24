class StockPicking < ApplicationRecord
  belongs_to :product
  belongs_to :batch,  optional: true
  belongs_to :origin_location, polymorphic: true, optional: true
  belongs_to :destination_location, polymorphic: true, optional: true
  belongs_to :origin_document, polymorphic: true
  has_many :transactions, dependent: :destroy
  has_many :batches, through: :transactions, dependent: :nullify

  enum status: { open: 0, partial: 1, completed: 2 }
end
