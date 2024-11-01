class InventoryItem < ApplicationRecord
  belongs_to :product
  belongs_to :inventory
  validates :quantity, presence: true
  validates :product, uniqueness: { scope: :inventory }

  def calculate_accuracy_and_create_transaction
    calculate_accuracy
    create_transaction
  end

  def difference
    quantity - product.quantity
  end

  private

  def calculate_accuracy
    b_a = 1 - ((quantity - actual_warehouse_qauntity).abs / quantity)
    b_a = 0 if b_a < -1
    update_column(:balance_accuracy, b_a.abs.round(4) * 100)
  end

  def actual_warehouse_qauntity
    @actual_warehouse_qauntity ||= inventory.warehouse.warehouses_products.where(product_id: product_id).sum(:quantity)
  end

  def create_transaction
    return unless inventory.sync_stock

    transaction_quantity = quantity - actual_warehouse_qauntity
    return if transaction_quantity.zero?

    transaction_type = transaction_quantity.negative? ? 'out' : 'in'

    inventory.warehouse.transactions.create(
      product: product,
      quantity: transaction_quantity.abs,
      transaction_type: transaction_type,
      user: inventory.user,
      note: inventory.number,
      date: inventory.date,
      inventory: inventory,
      transactorable_type: 'User',
      transactorable_id: inventory.user.id
    )
  end
end
