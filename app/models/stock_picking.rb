class StockPicking < ApplicationRecord
  belongs_to :product
  belongs_to :batch,  optional: true
  belongs_to :origin_location, polymorphic: true, optional: true
  belongs_to :destination_location, polymorphic: true, optional: true
  belongs_to :origin_document, polymorphic: true
  has_many :transactions, dependent: :destroy
  has_many :batches, through: :transactions, dependent: :nullify
  has_many :notifications, as: :origin, dependent: :destroy, inverse_of: :origin

  enum status: { open: 0, partial: 1, completed: 2 }

  after_create :notify_users

  private

  def notify_users
    origin_doc_type = origin_document_type
    origin_doc_id = origin_document_id

    Notification.create(
      origin: self,
      message: "Stock Picking ##{id} has been created for #{origin_doc_type} #{origin_doc_id}."
    )
  end
end
