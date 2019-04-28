class Transaction < ApplicationRecord
  belongs_to :warehouse
  belongs_to :product
  belongs_to :user
  belongs_to :order, optional: true
  belongs_to :delivery_note, optional: true

  enum transaction_type: %i[in out]

  after_create :update_product_count
  after_create :update_warehouse_product_relation

  after_commit :update_date,
               :update_product_count,
               :update_warehouse_product_relation,
                on: :create

  after_commit :update_product_count,
               :update_warehouse_product_relation,
                on: :update


  validates :quantity, numericality: { other_than: 0.0 }
  validates :quantity, presence: true
  validates :transaction_type, presence: true, inclusion: { in: %w(in out) }

  def update_date
    return if date.present?

    update_column(:date, Time.zone.now)
  end

  def update_product_count
    if transaction_type == 'in'
      product.quantity += quantity
    elsif transaction_type == 'out'
      product.quantity -= quantity
    end
    product.save
  end

  def update_warehouse_product_relation
    warehouse_product = WarehousesProduct.find_or_create_by(warehouse: warehouse, product: product)
    warehouse_product.quantity += quantity if transaction_type == 'in'
    warehouse_product.quantity -= quantity if transaction_type == 'out'
    warehouse_product.save
  end

  # # Bepack Specific function
  # def update_swiver
  #   return unless Rails.env.production?
  #   return if order.blank?
  #   return unless transaction_type == 'in'
  #   return unless product.is_final_product
  #   return unless warehouse.company.subdomain == 'bepack'
  #   Bepack::SwiverJobs::UpdateLotJob.perform_later(id)
  # end
end
