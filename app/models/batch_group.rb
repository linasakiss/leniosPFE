class BatchGroup < ApplicationRecord
  has_many :batches, dependent: :nullify
  belongs_to :product
  belongs_to :supplier, optional: true

  store :details, coder: JSON

  scope :available, -> { includes(:product, :supplier).where('batch_groups.quantity > ?', 0).order(id: :asc) }
  scope :unavailable, -> { includes(:product, :supplier).where('batch_groups.quantity <= ?', 0).order(id: :asc) }

  has_one_attached :qr_code
  has_one_attached :barcode

  after_create :update_total_quantity, :generate_qr_code_and_bar_code

  def generate_qr_code_and_bar_code
    GenerateQrBatchGroup.call(self)
    GenerateBarcodeBatchGroup.call(self)
  end

  def number_from_id
    (id || self.class.last&.id&.next || 1).to_s.rjust(7, '0')
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    result = result.where(product_id: params[:product_id]) if params[:product_id].present?
    result = result.where(supplier_id: params[:supplier_id]) if params[:supplier_id].present?
    result = result.joins(:product, :supplier).where('products.name ILIKE :search OR suppliers.name ILIKE :search OR batch_groups.number ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?

    result
  end

  private

  def update_total_quantity
    total_quantity = batches.sum(:quantity)
    update_columns(quantity: total_quantity, details: details.merge({ quantity: total_quantity }))
  end
end
