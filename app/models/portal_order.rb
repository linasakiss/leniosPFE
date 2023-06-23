class PortalOrder < ApplicationRecord
  include Storext.model
  store :data, coder: JSON
  belongs_to :portal
  belongs_to :order, optional: true, primary_key: :uuid, foreign_key: :supplier_order_uuid, inverse_of: :portal_order
  has_many :portal_order_items, dependent: :destroy
  has_many :comments, dependent: :destroy

  enum status: { 'cart' => 0, 'draft' => 1, 'submitted' => 2, 'confirmed' => 3, 'received' => 4, 'rejected' => 5, 'archived' => 6 }

  store_attributes :data do
    stocked Boolean, default: false
  end

  def portal_order_items_with_instances
    result = []
    p_o_items = portal_order_items.pluck(:id, :product_uuid, :quantity)
    Apartment::Tenant.switch(portal.supplier.subdomain) do
      Product.where(uuid: portal_order_items.pluck(:product_uuid)).each_with_index do |product, _i|
        result << OpenStruct.new.tap do |portal_order_item|
          po_item = p_o_items.find { |a| a[1] == product.uuid }
          portal_order_item.id = po_item[0]
          portal_order_item.quantity = po_item[2]
          portal_order_item.product = product
        end
      end
    end
    result
  end

  def confirm!
    order_params = attributes.slice('note', 'duedate').merge({ customer_id: Customer.find_by(uuid: portal.supplier_customer_id).id })
    transaction do
      order = Order.create(order_params)
      portal_order_items.each do |poi|
        product = Product.find_by(uuid: poi.product_uuid)
        order.workorders << Workorder.create(product: product, quantity: poi.quantity, internal: false)
      end
      update(order: order)
      confirmed!
    end
  end

  def submit!(params)
    transaction do
      update(params)
      set_number
      portal_order_items_with_instances.each do |poi|
        Product.find_or_initialize_by(uuid: poi.product.uuid).tap do |product|
          product.name = poi.product.name
          product.picture = poi.product.picture if poi.product.picture.attached?
          product.uuid = poi.product.uuid
          product.is_component = true
          product.save if product.id.blank?
          product.update_column(:foreign_portal_id, portal.id)
        end
      end
      submitted!
    end
  end

  def set_number
    next_number = portal.portal_orders.maximum(:number)&.gsub("#{portal.uuid.split('-').first}-", '').to_i + 1
    self.number = portal.uuid.split('-').first + "-#{next_number.to_s.rjust(4, '0')}"
    save
  end

  def send_confirmation_email
    portal.portal_users.where(status: 'accepted').find_each do |user|
      Delayed::Job.enqueue(Notify::ConfirmedPortalOrder.new(user.id, id))
    end
  end

  def reject!
    update(status: 5)
  end

  def send_rejection_email
    portal.portal_users.where(status: 1).find_each do |user|
      Delayed::Job.enqueue(Notify::RejectedPortalOrder.new(user.id, id))
    end
  end
end
