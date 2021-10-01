class Transaction < ApplicationRecord
  default_scope { order('date DESC NULLS LAST') }

  belongs_to :warehouse
  belongs_to :product
  belongs_to :user
  belongs_to :order, optional: true
  belongs_to :delivery_note, optional: true
  belongs_to :inventory, optional: true
  belongs_to :transactionable, polymorphic: true, optional: true

  enum transaction_type: { in: 0, out: 1 }

  after_commit :update_counts, on: :create
  after_commit :update_product_count, on: :update
  after_commit :update_warehouse_product_relation, on: :update
  before_destroy :reset_counts
  # after_commit :update_swiver, on: :create

  validates :quantity, numericality: { other_than: 0.0 }
  validates :quantity, presence: true
  validates :transaction_type, presence: true, inclusion: { in: %w[in out] }

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result
               .joins(:warehouse, :product, :user)
               .where('products.name ILIKE :search OR users.firstname ILIKE :search OR warehouses.name ILIKE :search OR transactions.note ILIKE :search', search: "%#{params[:search].strip}%")
    end

    result
  end

  def update_counts
    # return if rake_command?

    transaction do
      update_product_count
      update_warehouse_product_relation
      update_remaining_quantity
    end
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

  def update_remaining_quantity
    warehouse_product = WarehousesProduct.find_or_create_by(warehouse: warehouse, product: product)
    update_column(:remaining_quantity, warehouse_product.quantity)
  end

  def reset_counts
    transaction do
      reset_product_count
      reset_warehouse_product_relation
    end
  end

  def reset_product_count
    if transaction_type == 'in'
      product.quantity -= quantity
    elsif transaction_type == 'out'
      product.quantity += quantity
    end
    product.save
  end

  def reset_warehouse_product_relation
    warehouse_product = WarehousesProduct.find_or_create_by(warehouse: warehouse, product: product)
    warehouse_product.quantity -= quantity if transaction_type == 'in'
    warehouse_product.quantity += quantity if transaction_type == 'out'
    warehouse_product.save
  end

  def rake_command?
    ENV['_']&.include? 'rake'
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
