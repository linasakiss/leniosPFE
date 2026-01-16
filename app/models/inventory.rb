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

    update(processing: true) if sync_stock

    Delayed::Job.enqueue(Inventories::ProcessInventoryItemsJob.new(Apartment::Tenant.current, id))
  end

  def process_inventory_items
    transaction do
      inventory_items.each(&:calculate_accuracy_and_create_transaction)
      update_inventory_accuracy
      reset_non_present_articles_to_zero if sync_stock
      reset_non_existent_batches_to_zero if sync_stock
      update_columns(status: 'confirmed', processing: false)
    end

    cleanup_warehouses_products
  end

  def confirmed?
    status == 'confirmed'
  end

  def draft?
    status == 'draft'
  end

  def cleanup_warehouses_products
    grouped_warehouses_products = warehouse.warehouses_products.where.not(quantity: 0).pluck(:product_id, :quantity).to_h
    grouped_inventory_items = inventory_items.group(:product_id).sum(:quantity)

    grouped_warehouses_products.each do |product_id, quantity|
      transaction_quantity = grouped_inventory_items[product_id].to_f - quantity
      next if transaction_quantity.zero?

      transaction_type = transaction_quantity.negative? ? 'out' : 'in'

      warehouse.transactions.create(
        product_id: product_id,
        quantity: transaction_quantity.abs,
        transaction_type: transaction_type,
        user: user,
        note: number,
        date: Time.zone.now,
        inventory: self,
        transactorable_type: 'User',
        transactorable_id: user.id,
        transactionable: inventory_items.find_by(product_id: product_id)
      )
    end
  end

  private

  # resets products absent from inventory.
  def reset_non_present_articles_to_zero
    product_quantity_per_batch = Hash.new(0)
    inventory_articles_ids = inventory_items.map(&:product_id)
    unused_warehouse_products = warehouse.warehouses_products.where.not(product_id: inventory_articles_ids)
    unused_product_ids = unused_warehouse_products.pluck(:product_id)
    warehouse.batches.where(product_id: unused_product_ids).find_each do |batch|
      remaining_quantity = batch.total_per_warehouses.find { |available_batch| available_batch.id == warehouse.id }&.available_batch_quantity

      next unless remaining_quantity

      transaction_quantity = product_quantity_per_batch[batch.product_id] += remaining_quantity

      next if transaction_quantity.zero?

      transaction_type = remaining_quantity.negative? ? 'in' : 'out'
      warehouse.transactions.create(
        product_id: batch.product_id,
        quantity: remaining_quantity.abs,
        transaction_type: transaction_type,
        transactorable: user,
        note: number,
        date: Time.zone.now,
        inventory: self,
        batch_id: batch.id,
        transactionable: inventory_items.find { |item| item.batch_id == batch.id } # to check
      )
    end

    unused_warehouse_products.each do |warehouse_product|
      transaction_quantity = warehouse_product.quantity - product_quantity_per_batch[warehouse_product.product_id]
      next if transaction_quantity.zero?

      transaction_type = transaction_quantity.negative? ? 'in' : 'out'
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

  # Reset batches not included in inventory items to zero quantity.
  # Unlike reset_non_present_articles_to_zero (which resets products absent from inventory),
  # this method resets batches whose product exists in inventory but the batch itself doesn't.
  def reset_non_existent_batches_to_zero
    inventory_batch_ids = inventory_items.where.not(batch_id: nil).map(&:batch_id)
    inventory_product_ids = inventory_items.where.not(batch_id: nil).map(&:product_id)
    unused_batches = warehouse.batches.where(product_id: inventory_product_ids).where.not(id: inventory_batch_ids)
    unused_batches.each do |batch|
      remaining_quantity = batch.total_per_warehouses.find { |available_batch| available_batch.id == warehouse.id }&.available_batch_quantity
      next unless remaining_quantity

      transaction_type = remaining_quantity.negative? ? 'in' : 'out'
      warehouse.transactions.create(
        product_id: batch.product_id,
        quantity: remaining_quantity,
        transaction_type: transaction_type,
        transactorable: user,
        note: number,
        date: Time.zone.now,
        inventory: self,
        batch_id: batch.id,
        transactionable: inventory_items.find { |item| item.batch_id == batch.id }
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
