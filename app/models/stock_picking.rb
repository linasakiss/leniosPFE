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

  after_commit :notify_users, on: :create

  def self.filtered_params(params)
    result = current_scope || self

    return result if params.nil?

    # Ensure the product table is joined correctly
    result = result.joins(:product).where('products.name ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?

    result
  end

  def origin_document_name
    value =
      case origin_document_type
      when 'Production'   then origin_document&.number
      when 'Workorder'    then origin_document&.beautiful_name
      when 'User'         then origin_document&.full_name
      when 'Order'        then origin_document&.beautiful_number
      when 'DeliveryNote' then origin_document&.beautiful_number
      end
    value.presence || "#{origin_document_type} #{origin_document_id}"
  end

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
