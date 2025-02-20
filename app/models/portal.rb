class Portal < ApplicationRecord
  belongs_to :supplier, class_name: 'Company'
  belongs_to :customer, class_name: 'Company'
  belongs_to :supplier_customer, class_name: 'Customer', inverse_of: :portal, primary_key: :uuid
  has_many :portal_products, dependent: :destroy
  has_many :portal_users, dependent: :destroy
  has_many :portal_orders, dependent: :nullify

  validates :supplier_customer_id, uniqueness: { scope: :supplier_id, message: :has_already_portal }

  has_paper_trail

  after_commit :create_supplier_for_customer, on: :create

  def portal_products_with_instances(params, subdomain = 'public')
    result = []
    pps = portal_products.filtered_params(params, subdomain).order(id: :asc)
    pps_uuids = pps.pluck(:product_uuid)
    Apartment::Tenant.switch(supplier.subdomain) do
      Product.where(uuid: pps_uuids).includes(:picture_attachment).each_with_index do |product, _i|
        pp = pps.find { |pp| pp.product_uuid == product.uuid }
        result << OpenStruct.new.tap do |portal_product|
          portal_product.id = pp.id
          portal_product.product = product
          portal_product.picture = product.picture
          portal_product.min_quantity = pp.min_quantity
          portal_product.max_quantity = pp.max_quantity
          portal_product.note = pp.note
        end
      end
    end
    result
  end

  def users
    Apartment::Tenant.switch(customer.subdomain) do
      User.where(uuid: portal_users.map(&:user_uuid))
    end
  end

  def name
    "Portal : #{supplier_customer.name}"
  end

  def link
    Rails.application.routes.url_helpers.portal_frontend_url(host: Rails.configuration.x.host.name, supplier_subdomain: supplier.subdomain, subdomain: customer.subdomain, protocol: :https).gsub('blockbrains.solutions', Rails.configuration.x.host.name)
  end

  def create_supplier_for_customer
    Apartment::Tenant.switch(customer.subdomain) do
      Supplier.find_or_initialize_by(uuid: supplier.uuid).tap do |sup|
        sup.name = supplier.name
        sup.portal_url = link
        sup.save if sup.id.blank?
      end
    end
  end

  def self.filtred_params(params)
    result = current_scope || self

    if params
      customer_uuid = Customer.where('name iLIKE ?', "%#{params}%").pluck(:uuid)
      result.where(supplier_customer_id: customer_uuid)
    else
      result
    end
  end
end
