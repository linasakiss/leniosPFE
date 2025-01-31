class Inventory < ApplicationRecord
  include WithUUID

  belongs_to :user
  belongs_to :warehouse

  has_many :inventory_items, dependent: :destroy
  has_many :transactions, dependent: :nullify

  accepts_nested_attributes_for :inventory_items, allow_destroy: true

  scope :confirmed, -> { where(status: 1) }

  validates :number, presence: true, uniqueness: { scope: :status }
  validates :date, presence: true

  enum status: { 'draft' => 0, 'confirmed' => 1 }

  def self.find_number
    last_number = last&.number
    return 'INVENT-0001' if last_number.blank?

    n = /\d+/.match(last_number).to_s.to_i
    new_number = n + 1
    last_number.gsub(n.to_s.rjust(4, '0'), new_number.to_s.rjust(4, '0'))
  end

  def confirm!
    return errors.add(:status, :already_confirmed, message: 'Inventory already confirmed') if confirmed?

    transaction do
      inventory_items.each(&:calculate_accuracy_and_create_transaction)
      update_inventory_accuracy
      reset_non_present_articles_to_zero if sync_stock
      update_column(:status, 'confirmed')
    end
  end

  def confirmed?
    status == 'confirmed'
  end

  def draft?
    status == 'draft'
  end

  private

  def reset_non_present_articles_to_zero
    inventory_articles_ids = inventory_items.map(&:product_id)
    unused_warehouse_products = warehouse.warehouses_products.where.not(product_id: inventory_articles_ids)
    unused_warehouse_products.each do |warehouse_product|
      transaction_type = warehouse_product.quantity.negative? ? 'in' : 'out'
      warehouse.transactions.create(
        product_id: warehouse_product.product_id,
        quantity: warehouse_product.quantity.abs,
        transaction_type: transaction_type,
        transactorable: user,
        note: number,
        date: date,
        inventory: self
      )
    end
  end

  def update_inventory_accuracy
    total_difference = inventory_items.sum { |item| item.difference.abs }
    total_actual_quantity = inventory_items.sum(&:theoretical_stock)

    accuracy = if total_actual_quantity.zero?
                 0
               else
                 100 - ((total_difference / total_actual_quantity) * 100)
               end

    update_column(:balance_accuracy, accuracy.round(2))
  end
end
