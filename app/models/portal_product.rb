class PortalProduct < ApplicationRecord
  belongs_to :portal
  belongs_to :product, foreign_key: :product_uuid, primary_key: :uuid, inverse_of: :portal_products

  has_paper_trail

  validates :product_uuid, presence: true, uniqueness: { scope: :portal, message: :has_already_product }
  has_many :portal_order_items, dependent: :nullify

  def self.filtered_params(params, subdomain = 'public')
    result = current_scope || self
    return result if params.nil?

    if params[:search].present?
      Apartment::Tenant.switch!(subdomain)
      result = result.joins(:product).where('products.name  ILIKE :search OR products.reference ILIKE :search OR products.code ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?
    end
    result
  end

  def product
    Apartment::Tenant.switch(portal.supplier.subdomain) do
      return Product.find_by(uuid: product_uuid)
    end
  end
end
