class Odoo < Integration
  validate :auth_is_working_and_uid_saved
  before_save :update_installed_modules

  store_attributes :connection_paramaters do
    url String, default: ''
    db String, default: ''
    username String, default: ''
    password String, default: ''
  end

  store_attributes :hidden_fields do
    uid Integer, default: ''
    installed_modules Array, default: []
  end

  def update_installed_modules
    self.installed_modules = Integrations::Odoo::Models::Module.new({}, self).where(state: 'installed').map(&:name)
  end

  def auth_is_working_and_uid_saved
    uid = Integrations::Odoo::Client.new(url, db, username, password).authenticate
    if uid.is_a?(Integer)
      self.uid = uid
    else
      errors.add(:password, :not_valid)
      errors.add(:username, :not_valid)
      false
    end
  rescue RuntimeError, SocketError
    errors.add(:url, :not_valid)
    false
  rescue XMLRPC::FaultException, ArgumentError => e
    error_msg = e.message.match?(/.*FATAL:(?<error>.*+)/) ? e.message.match(/.*FATAL:(?<error>.*+)/)[:error]&.strip : e.message
    errors.add(:base, error_msg)
  end

  def execute_view_action(action_name)
    case action_name
    when 'sync_manufacturing_orders'
      Integrations::Odoo::Flows::SyncManufacturingOrders.new(Company.find_by(subdomain: Apartment::Tenant.current)).call
    else
      false
    end
  end

  def on_update_callbacks(object)
    public_send("on_#{object.class.to_s.downcase}_update_callbacks", object)
  end

  def on_create_callbacks(object)
    public_send("on_#{object.class.to_s.downcase}_create_callbacks", object)
  end

  def on_workorder_update_callbacks(workorder)
    Integrations::Odoo::Models::ManufacturingOrder.find(workorder.order.reference).update(qty_producing: workorder.produced_quantity) if workorder.product.reference && workorder.order.reference
  end

  def on_waste_create_callbacks(waste)
    Integrations::Odoo::Models::Scrap.create(name: "SP/#{waste.production.batch_number}", date_done: waste.production.created_at.strftime('%Y-%m-%d %H:%M:%S'), production_id: waste.production.workorder.reference.to_i, product_uom_id: Integrations::Odoo::Models::Product.find(waste.product.reference).uom_id[0], product_id: waste.product.reference, scrap_qty: waste.quantity, state: 'draft') if waste.product.reference && waste.quantity.positive?
  end

  def on_waste_update_callbacks(waste)
    Integrations::Odoo::Models::Scrap.find_or_create_by(name: "SP/#{waste.production.batch_number}", date_done: waste.production.created_at.strftime('%Y-%m-%d %H:%M:%S'), production_id: waste.production.workorder.reference.to_i, product_id: waste.product.reference.to_i, product_uom_id: Integrations::Odoo::Models::Product.find(waste.product.reference).uom_id[0]).update(scrap_qty: waste.quantity) if waste.product.reference
  end
end
