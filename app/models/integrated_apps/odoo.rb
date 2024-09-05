class Odoo < Integration
  validate :auth_is_working_and_uid_saved
  before_save :update_installed_modules

  store_attributes :connection_paramaters do
    url String, default: ''
    db String, default: ''
    username String, default: ''
    password String, default: ''
    language String, default: 'en_US'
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
    when 'sync_finished_products_with_bom'
      Integrations::Odoo::Flows::SyncFinishedProductsWithBom.new(Company.find_by(subdomain: Apartment::Tenant.current)).call
    else
      false
    end
  end

  def on_update_callbacks(object)
    method_name = "on_#{object.class.to_s.downcase}_update_callbacks"
    public_send(method_name, object) if respond_to?(method_name)
  end

  def on_create_callbacks(object)
    method_name = "on_#{object.class.to_s.downcase}_create_callbacks"
    public_send(method_name, object) if respond_to?(method_name)
  end

  def on_destroy_callbacks(object)
    method_name = "on_#{object['class'].downcase}_destroy_callbacks"
    public_send(method_name, object) if respond_to?(method_name)
  end

  def on_production_create_callbacks(object)
    return unless object&.workorder&.order&.reference

    mo = Integrations::Odoo::Models::ManufacturingOrder.find(object.workorder.order.reference)
    return if mo.nil? || mo.state == 'done'

    leanios_wo_consumptions = object.workorder.consumed_articles_without_waste
    push_consumed_articles(leanios_wo_consumptions, mo)

    consumed_electricity = object.workorder.productions.sum(:consumed_electricity).round(2).to_f
    electricity_move_raw = mo.move_raws.select { |mv_r| mv_r if mv_r.product_uom[1] == 'KW' } if consumed_electricity
    electricity_move_raw&.first&.update(quantity_done: consumed_electricity.to_f / 1000)
  end

  def on_production_update_callbacks(object)
    on_production_create_callbacks(object)
  end

  def push_consumed_articles(consumed_articles, manufacturing_order)
    return if Integrations::Odoo::Models::ManufacturingOrder.find(manufacturing_order.id).state == 'done'

    manufacturing_order.move_raws.each do |move_raw|
      product_consumption = consumed_articles.select { |consumption| consumption[0][2]&.to_i == move_raw.product_id[0] }&.first&.second
      next if product_consumption.nil? || product_consumption&.zero? || (move_raw.quantity_done == product_consumption)

      if move_raw.move_line_ids.count > 1 && move_raw.move_lines.sum(&:product_uom_qty) != 0
        rest = product_consumption
        move_raw.move_lines.each do |move_line|
          break if rest.zero? || rest.negative? || Integrations::Odoo::Models::ManufacturingOrder.find(manufacturing_order.id).state == 'done'

          qty = rest > move_line.product_uom_qty ? move_line.product_uom_qty : rest
          move_line.update(qty_done: qty)
          rest -= qty
        end
      elsif move_raw.move_line_ids.count > 1 && move_raw.move_lines.sum(&:product_uom_qty).zero? && product_consumption.to_f >= 0
        move_raw.move_lines.first.update(qty_done: product_consumption)
      elsif product_consumption.to_f >= 0
        move_raw.update(quantity_done: product_consumption)
      end
    end
  end

  def on_workorder_update_callbacks(workorder)
    mo = Integrations::Odoo::Models::ManufacturingOrder.find(workorder.order.reference)
    return if mo&.state == 'done'

    consumed_electricity = workorder.productions.sum(:consumed_electricity).round(2).to_f
    electricity_move_raw = mo.move_raws.select { |mv_r| mv_r if mv_r.product_uom[1] == 'KW' } if consumed_electricity
    electricity_move_raw&.first&.update(quantity_done: consumed_electricity.to_f / 1000)

    mo.update(qty_producing: workorder.produced_quantity) if workorder&.product&.reference && workorder&.order&.reference
    if workorder.consumed_articles_without_waste.blank?
      mo.move_raws.each do |move_raw|
        return true if Integrations::Odoo::Models::ManufacturingOrder.find(workorder.order.reference).state == 'done'

        if move_raw.move_line_ids.count > 1
          move_raw.move_lines.each do |move_line|
            move_line.update(qty_done: 0)
          end
        else
          move_raw.update(quantity_done: 0)
        end
      end
    else
      push_consumed_articles(workorder.consumed_articles_without_waste, mo)
    end
  end

  def on_workorder_create_callbacks(workorder); end

  def on_production_destroy_callbacks(workorder); end

  def on_waste_create_callbacks(waste)
    return if waste.production&.workorder && Integrations::Odoo::Models::ManufacturingOrder.find(waste.production&.workorder&.reference&.to_i)&.state == 'done'

    if waste.production&.workorder&.reference && waste.product.reference && waste.quantity.positive? && Integrations::Odoo::Models::Product.find(waste.product.reference.to_i)
      odoo_waste = Integrations::Odoo::Models::Scrap.find_or_create_by(
        name: "SP/#{waste.waste_type}/#{waste.production.batch_number}",
        leanios_name: "SP/#{waste.waste_type}/#{waste.production.batch_number}",
        date_done: waste.production.date.strftime('%Y-%m-%d %H:%M:%S'),
        production_id: waste.production.workorder.reference.to_i,
        product_uom_id: Integrations::Odoo::Models::Product.find(waste.product.reference.to_i).uom_id[0],
        product_id: waste.product.reference.to_i,
        scrap_qty: waste.quantity,
        state: 'draft',
        scrap_location_id: scrap_location_id
      )
    end

    return if odoo_waste.blank?

    waste.update_column(:reference, odoo_waste.id)
    update_lot(odoo_waste.id)
    Integrations::Odoo::Models::Scrap.find(odoo_waste&.id)&.create_stock_move
  end

  def on_waste_update_callbacks(waste)
    return if waste&.production&.workorder&.reference.nil? || waste&.product&.reference.nil? || Integrations::Odoo::Models::ManufacturingOrder.find(waste.production&.workorder&.reference.to_i)&.state == 'done' || Integrations::Odoo::Models::Product.find(waste.product&.reference&.to_i).nil? || waste.quantity <= 0

    odoo_waste = Integrations::Odoo::Models::Scrap.find_by(id: waste.reference&.to_i) if waste.reference

    if odoo_waste
      odoo_waste.update(
        leanios_name: "SP/#{waste.waste_type}/#{waste.production.batch_number}",
        production_id: waste.production.workorder.reference.to_i,
        product_id: waste.product.reference.to_i,
        product_uom_id: Integrations::Odoo::Models::Product.find(waste.product.reference.to_i).uom_id[0],
        scrap_qty: waste.quantity,
        date_done: waste.production.date.strftime('%Y-%m-%d %H:%M:%S'),
        scrap_location_id: scrap_location_id
      )
      odoo_waste_id = odoo_waste.id
    else
      odoo_waste = Integrations::Odoo::Models::Scrap.create(
        name: "SP/#{waste.waste_type}/#{waste.production.batch_number}",
        leanios_name: "SP/#{waste.waste_type}/#{waste.production.batch_number}",
        date_done: waste.production.date.strftime('%Y-%m-%d %H:%M:%S'),
        production_id: waste.production.workorder.reference.to_i,
        product_uom_id: Integrations::Odoo::Models::Product.find(waste.product.reference.to_i).uom_id[0],
        product_id: waste.product.reference.to_i,
        scrap_qty: waste.quantity,
        state: 'draft',
        scrap_location_id: scrap_location_id
      )
      odoo_waste_id = odoo_waste
    end
    waste.update_column(:reference, odoo_waste_id)
    update_lot(odoo_waste_id)
  end

  def on_waste_destroy_callbacks(waste)
    # To refactor we can't delete a done Scrap in Odoo

    # return if waste.production&.workorder && Integrations::Odoo::Models::ManufacturingOrder.find(waste.production&.workorder&.reference&.to_i)&.state == 'done'

    # odoo_waste = Integrations::Odoo::Models::Scrap.find_by(leanios_name: "SP/#{waste.waste_type}/#{waste.production.batch_number}", product_id: waste.product.reference.to_i)
    # odoo_waste&.update(state: 'draft')
    # odoo_waste&.destroy if odoo_waste&.reload&.state != 'done'
  end

  def scrap_location_id
    Integrations::Odoo::Models::Location.where(scrap_location: true).last.id
  end

  def update_lot(odoo_waste_id)
    odoo_waste = Integrations::Odoo::Models::Scrap.find(odoo_waste_id) if odoo_waste_id.is_a?(Integer)
    odoo_waste.update(lot_id: odoo_waste.lot.id, location_id: odoo_waste.stock_move.location_id[0]) if odoo_waste&.lot&.id&.present? && odoo_waste&.stock_move&.location_id
  end
end
