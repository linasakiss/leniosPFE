class InventoryItem < ApplicationRecord
  belongs_to :product
  belongs_to :inventory
  belongs_to :batch, optional: true

  has_many :transactions, as: :transactionable, inverse_of: :transactionable, dependent: :nullify

  validates :quantity, presence: true
  validates :batch_id, uniqueness: true, allow_nil: true

  validate :only_one_nil_batch_per_product_inventory

  def calculate_accuracy_and_create_transaction
    calculate_accuracy
    create_transaction
  end

  def difference_previous_async
    quantity - theoretical_stock_previous_async if theoretical_stock_previous_async
  end

  def difference
    quantity - actual_warehouse_qauntity
  end

  def theoretical_stock
    actual_warehouse_qauntity
  end

  def theoretical_stock_previous_async
    @theoretical_stock_previous_async = if balance_accuracy && balance_accuracy != 0
                                          ((actual_warehouse_qauntity * 100) / balance_accuracy).ceil
                                        else
                                          actual_warehouse_qauntity
                                        end
  end

  private

  def calculate_accuracy
    if actual_warehouse_qauntity.zero?
      update_column(:balance_accuracy, 0)
      return 0
    end
    update_column(:balance_accuracy, (quantity / actual_warehouse_qauntity * 100).round(2))
  end

  def actual_warehouse_qauntity
    @actual_warehouse_qauntity = if batch.present?
                                   batch.total_per_warehouses.find { |available_batch| available_batch.id == inventory.warehouse.id }&.available_batch_quantity
                                 else
                                   inventory.warehouse.warehouses_products.where(product_id: product_id).sum(:quantity)
                                 end
  end

  def only_one_nil_batch_per_product_inventory
    return unless batch_id.nil?

    exists = InventoryItem.where(
      inventory_id: inventory_id,
      product_id: product_id,
      batch_id: nil
    ).where.not(id: id).exists?

    return unless exists

    errors.add(:batch_id, I18n.t('activerecord.errors.models.inventory_item.attributes.batch.only_one_inventory_item_unbatched'))
  end

  def create_transaction
    return unless inventory.sync_stock

    transaction_quantity = quantity - actual_warehouse_qauntity
    return if transaction_quantity.zero?

    transaction_type = transaction_quantity.negative? ? 'out' : 'in'

    inventory.warehouse.transactions.create!(
      product: product,
      quantity: transaction_quantity.abs,
      transaction_type: transaction_type,
      user: inventory.user,
      note: inventory.number,
      date: inventory.date,
      inventory: inventory,
      transactorable_type: 'User',
      transactorable_id: inventory.user.id,
      batch_id: batch_id,
      transactionable: self
    )
  end
end
