class AllocatedProduct < ApplicationRecord
  belongs_to :product
  belongs_to :workorder
  belongs_to :batch
  belongs_to :product_association, class_name: 'Association', foreign_key: :association_id, optional: true, inverse_of: :allocated_products
  belongs_to :iteration, optional: true

  validates :quantity, numericality: { greater_than: 0 }

  validate :batch_validations

  scope :for_product, ->(product_id) { where(product_id: product_id) }

  after_commit :update_batch_locked_quantity, :assign_used_batch, on: %i[create update]
  after_destroy :update_batch_locked_quantity

  def allocated_quantity_exceeds_required_quantity?
    true if product_association.required_component_quantity(workorder) < workorder.allocated_products.for_product(product.id).sum(:quantity)
  end

  def batch_validations
    return unless batch

    batch.locked_quantity = batch.allocated_products.where.not(id: id).sum(:quantity) if id

    if batch.product.id != product.id
      errors.add(:product, :no_match_with_batch_product)
    end

    return unless batch.unallocated_quantity < quantity

    errors.add(:quantity, :unsuficient_batch_quantity)
  end

  def assign_used_batch
    workorder_used_batches = workorder.data.merge(used_batches: workorder.used_batches.merge(product_id => batch_id))

    workorder.update_column(:data, workorder_used_batches)
  end

  def update_batch_locked_quantity
    batch.update(locked_quantity: batch.allocated_products.sum(:quantity))
  end
end
