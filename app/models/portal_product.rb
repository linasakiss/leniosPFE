class PortalProduct < ApplicationRecord
  belongs_to :portal
  belongs_to :product, foreign_key: :product_uuid, primary_key: :uuid, inverse_of: :portal_products

  validates :product_uuid, presence: true, uniqueness: { scope: :portal, message: :has_already_product }
  has_many :portal_order_items, dependent: :nullify

  def product
    Apartment::Tenant.switch(portal.supplier.subdomain) do
      return Product.find_by(uuid: product_uuid)
    end
  end
end
