class Transaction < ApplicationRecord
  scope :ordred, -> { order('date DESC NULLS LAST') }

  belongs_to :warehouse
  belongs_to :product
  belongs_to :user
  belongs_to :order, optional: true
  belongs_to :delivery_note, optional: true
  belongs_to :inventory, optional: true
  belongs_to :transactionable, polymorphic: true, optional: true

  enum transaction_type: { in: 0, out: 1 }

  after_commit :update_counts_on_create, on: :create
  after_commit :update_counts_on_update, on: :update
  before_destroy :reset_counts

  validates :quantity, numericality: { other_than: 0.0 }
  validates :quantity, presence: true
  validates :transaction_type, presence: true, inclusion: { in: %w[in out] }

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.joins(:warehouse, :product, :user).where('products.name ILIKE :search OR users.firstname ILIKE :search OR warehouses.name ILIKE :search OR transactions.note ILIKE :search', search: "%#{params[:search].strip}%")

    end
    result = result.includes(:warehouse, :product, :user)
    result = result.where('transactions.date >= ?', params[:since]) if params[:since]

    result = result.where('transactions.date <= ?', params[:till]) if params[:till]

    result = result.where(transaction_type: params[:transaction_type]) if params[:transaction_type]
    result = result.where(warehouse_id: params[:warehouse_id]) if params[:warehouse_id]
    result = result.includes(:product).where(products: { name: params[:product_name] }) if params[:product_name]
    result
  end

  def update_counts_on_create
    transaction do
      update_warehouse_product_relation_on_create
      update_product_count
    end
  end

  def update_counts_on_update
    transaction do
      update_warehouse_product_relation_on_update
      update_product_count
    end
  end

  def update_product_count
    product.reset_and_calculate_global_stock
    product.save!
  end

  def update_warehouse_product_relation_on_create
    warehouse_product = WarehousesProduct.find_or_create_by(warehouse: warehouse, product: product)
    update_warehouse_product_quantity(warehouse_product)
    update_remaining_quantity(warehouse_product)
  end

  def update_warehouse_product_relation_on_update
    warehouse_product = WarehousesProduct.find_or_create_by(warehouse: warehouse, product: product)
    update_warehouse_product_quantity(warehouse_product)
  end

  def update_warehouse_product_quantity(warehouse_product)
    warehouse_product.quantity += quantity if transaction_type == 'in'
    warehouse_product.quantity -= quantity if transaction_type == 'out'
    warehouse_product.save
  end

  def update_remaining_quantity(warehouse_product)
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
end
