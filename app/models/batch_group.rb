class BatchGroup < ApplicationRecord
  include BatchBarcodeHelper

  has_many :batches, dependent: :nullify
  belongs_to :product
  belongs_to :supplier, optional: true
  belongs_to :warehouse, optional: true

  store :details, coder: JSON

  has_paper_trail

  scope :available, -> { includes(:product, :supplier).where('batch_groups.quantity > ?', 0) }
  scope :unavailable, -> { includes(:product, :supplier).where('batch_groups.quantity <= ?', 0) }

  has_one_attached :qr_code
  has_one_attached :barcode

  after_create :update_total_quantity
  after_commit :generate_qr_code_and_bar_code, on: :create

  def save_qr_details_and_generate_codes
    details = {}
    details['product_name'] = product.name
    details['product_code'] = product.code if product.code
    details['lot_number'] = number
    details['supplier'] = supplier.name if supplier
    details['expiration_date'] = expiration_date.strftime('%Y%m%d') if expiration_date
    details['production_date'] = production_date.strftime('%Y%m%d') if production_date
    update_column(:details, details)
    generate_qr_code_and_bar_code
  end

  def generate_qr_code_and_bar_code
    GenerateQrBatchGroup.new(self, Apartment::Tenant.current).call
    update_column(:code, gs1_ean_128_code)
    GenerateBarcodeBatchGroup.new(self, Apartment::Tenant.current).call
  end

  def number_from_id
    "G#{(id || self.class.last&.id&.next || 1).to_s.rjust(7, '0')}"
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    result = result.where(product_id: params[:product_id]) if params[:product_id].present?
    result = result.where(supplier_id: params[:supplier_id]) if params[:supplier_id].present?
    result = result.joins(:product, :supplier).where('products.name ILIKE :search OR suppliers.name ILIKE :search OR batch_groups.number ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?

    result
  end

  def locked_quantity
    batches.sum(:quantity)
  end

  def label
    current_company = Company.find_by(subdomain: Apartment::Tenant.current)

    {
      "text": {
        "title": number,
        "greet": product.name,
        "company": "Powered by #{current_company.name}",
        "qrCode": details.except(:order_name, :production_date, :quantity).to_s,
        "lines": [
          { "label": 'OF origine', "value": details[:order_name] },
          { "label": 'Production Date', "value": details[:production_date] },
          { "label": 'Quantity', "value": details[:quantity] }
        ]
      }
    }
  end

  private

  # to check for when create batch group form operator view !
  def update_total_quantity
    # total_quantity = batches.sum(:quantity)
    # update_columns(quantity: total_quantity, details: details.merge({ quantity: total_quantity }))
  end
end
