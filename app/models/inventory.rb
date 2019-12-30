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

  enum status: %w[draft confirmed]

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
      next if warehouse_product.quantity.zero?

      transaction_type = warehouse_product.quantity.negative? ? 'in' : 'out'
      warehouse.transactions.create(
        product_id: warehouse_product.product_id,
        quantity: warehouse_product.quantity.abs,
        transaction_type: transaction_type,
        user: user,
        note: number,
        date: date,
        inventory: self
      )
    end
  end

  def update_inventory_accuracy
    avg = inventory_items.average(:balance_accuracy)
    update_column(:balance_accuracy, avg)
  end
end




  Warehouse.all.each do |warehouse|
    new_inv = Inventory.create(number: Inventory.find_number, date: Time.now, user: User.first, warehouse: warehouse)
    items = []
    warehouse.inventories.where(status: 'confirmed').find_each do |inv|
      items << inv.inventory_items.map { |item | item.attributes.except('id', 'inventory_id') }
    end
    items.flatten.each { |item| InventoryItem.create(item.merge(inventory_id: new_inv.id)) }
    pp new_inv
  end
