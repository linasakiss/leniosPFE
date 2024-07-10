class PortalOrderItem < ApplicationRecord
  belongs_to :portal_order
  belongs_to :portal_product

  has_paper_trail

  validates :product_uuid, presence: true, uniqueness: { scope: :portal_order, message: :has_already_product }

  validates :quantity, presence: true
  validate :min_max_quantities_validation

  def min_max_quantities_validation
    errors.add(:quantity, "min: #{portal_product.min_quantity}") if quantity < portal_product.min_quantity
    errors.add(:quantity, "max: #{portal_product.max_quantity}") if quantity > portal_product.max_quantity
  end
end
