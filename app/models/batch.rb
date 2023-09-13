class Batch < ApplicationRecord
  validates :number, uniqueness: true
  validates :number, presence: true

  has_many :transactions, dependent: :nullify
  has_many :allocated_products, dependent: :destroy

  belongs_to :product
  belongs_to :supplier, optional: true
  belongs_to :batch_group, optional: true

  scope :available, -> { includes(:product, :supplier).where('batches.quantity > ?', 0).order(id: :asc) }
  scope :unavailable, -> { includes(:product, :supplier).where('batches.quantity <= ?', 0).order(id: :asc) }
  store :details, coder: JSON

  has_one_attached :qr_code
  has_one_attached :barcode

  after_create :generate_qr_code_and_bar_code

  def generate_qr_code_and_bar_code
    GenerateQr.call(self)
    GenerateBarcodeBatch.call(self)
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

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    result = result.where(product_id: params[:product_id]) if params[:product_id].present?
    result = result.where(supplier_id: params[:supplier_id]) if params[:supplier_id].present?
    result = result.joins(:product, :supplier).where('products.name ILIKE :search OR suppliers.name ILIKE :search OR batches.number ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?

    result
  end

  def unallocated_quantity
    quantity.to_f - locked_quantity.to_f
  end

  def number_from_id
    (id || self.class.last&.id&.next || 1).to_s.rjust(7, '0')
  end

  def name
    "#{number} - #{product.name} - #{supplier&.name} - A.Q: #{unallocated_quantity}"
  end

  def available_on_warehouses
    warehouses = []
    Warehouse.undeleted_warehouse.find_each do |warehouse|
      quantity_in = warehouse.transactions.inbound.where(batch: self).sum(:quantity)
      quantity_out = warehouse.transactions.outbound.where(batch: self).sum(:quantity)
      warehouse.available_batch_quantity = quantity_in - quantity_out
      warehouses << warehouse if warehouse.available_batch_quantity.positive?
    end
    warehouses.sort_by(&:available_batch_quantity).reverse
  end
end
