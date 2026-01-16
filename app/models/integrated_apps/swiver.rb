class Swiver < Integration
  validate :token_is_working_save_default_data
  after_update_commit :create_and_sync_customer_and_supplier, if: :just_activated?

  store_attributes :connection_paramaters do
    api_key String, default: 'Générer un jeton sur votre compte swiver  Paramètres > Intégrations'
  end

  store_attributes :connection_warehouse do
    row_material_warehouse_id Integer, default: nil
    finished_product_warehouse_id Integer, default: nil
    stock_flow Boolean, default: false
    deliverynote_flow Boolean, default: false
    swiver_delivery_note Boolean, default: false
    supplier_delivery_note Boolean, default: false
    default_vat Integer, default: nil
    transaction_flow Boolean, default: false
  end

  store_attributes :hidden_fields do
    default_warehouse_id Integer, default: ''
    integration_id Integer, default: nil
    company_id Integer, default: nil
    units Hash, default: {}
    leanios_customer Integer, default: nil
    leanios_supplier Integer, default: nil
  end

  def token_is_working_save_default_data
    my_integration = Integrations::Swiver::Me.ping(api_key)
    warehouses = Integrations::Swiver::Warehouse.where(api_key, is_default: true)
    swiver_units = Integrations::Swiver::Unit.all(api_key)

    if warehouses.empty? || swiver_units.empty? || !my_integration
      errors.add(:api_key, :not_valid)
      return false
    end

    self.default_warehouse_id = warehouses.first.id
    self.integration_id = my_integration.id
    self.company_id = my_integration.company['id']
    self.units = swiver_units.each_with_object({}) do |unit, hash|
      hash[unit.code.to_s] = unit.id
    end
    return true if default_warehouse_id && swiver_units.any? && company_id && integration_id

    false
  end

  def just_activated?
    saved_change_to_status? && active?
  end

  def create_and_sync_customer_and_supplier
    self[:hidden_fields] ||= {}

    return unless integration_id && company_id && default_warehouse_id.present?

    if leanios_customer.blank?
      customer = create_leanios_customer
      if customer&.persisted?
        self.leanios_customer = customer.id
        save(validate: false)
        Integrations::Swiver::Flows::SyncCustomer.new(Apartment::Tenant.current).send_to_swiver(customer)
      else
        errors.add(:base, 'Failed to create Leanios customer')
      end
    end

    return if leanios_supplier.present?

    supplier = create_leanios_supplier
    if supplier&.persisted?
      self.leanios_supplier = supplier.id
      save(validate: false)
      Integrations::Swiver::Flows::SyncSupplier.new(Apartment::Tenant.current).send_supplier_to_swiver(supplier)
    else
      errors.add(:base, 'Failed to create Leanios supplier')
    end
  end

  def create_leanios_customer
    customer_params = {
      name: 'Leanios',
      contact_name: 'Leanios Customer',
      telephone: '00000000',
      email: 'LeaniosCompany@gmail.com',
      note: 'Created automatically by Swiver integration'
    }

    begin
      new_customer = ::Customer.create(customer_params)
      if new_customer.persisted?
        Rails.logger.info "Customer created in Leanios: #{new_customer.name}"
        return new_customer
      else
        Rails.logger.error "Failed to create customer in Leanios: #{new_customer.errors.full_messages.join(', ')}"
      end
    rescue StandardError => e
      Rails.logger.error "Error while creating customer in Leanios: #{e.message}"
    end

    nil
  end

  def create_leanios_supplier
    supplier_params = {
      name: 'Leanios',
      contact_name: 'Leanios Supplier',
      telephone: '00000000',
      email: 'LeaniosCompany@gmail.com'
    }

    begin
      new_supplier = ::Supplier.create(supplier_params)
      if new_supplier.persisted?
        Rails.logger.info "Supplier created in Leanios: #{new_supplier.name}"
        return new_supplier
      else
        Rails.logger.error "Failed to create supplier in Leanios: #{new_supplier.errors.full_messages.join(', ')}"
      end
    rescue StandardError => e
      Rails.logger.error "Error while creating supplier in Leanios: #{e.message}"
    end

    nil
  end

  def vats
    @vats ||= Integrations::Swiver::Vat.all(api_key)
  end

  def execute_view_action(action_name)
    case action_name
    when 'sync_warehouses'
      Integrations::Swiver::Flows::SyncWarehouse.new(Apartment::Tenant.current).send_to_leanios(Integrations::Swiver::Warehouse.all(api_key))
    when 'sync_products'
      Integrations::Swiver::Flows::SyncProductsToLeanios.new(Apartment::Tenant.current).send_to_leanios(Integrations::Swiver::Product.all(api_key))
    when 'sync_suppliers'
      Integrations::Swiver::Flows::SyncSupplier.new(Apartment::Tenant.current).sync_all_suppliers_to_swiver
    when 'sync_category'
      Integrations::Swiver::Flows::SyncCategoryToLeanios.new(Apartment::Tenant.current).call
    when 'sync_products_to_swiver'
      Integrations::Swiver::Flows::SyncProduct.new(Apartment::Tenant.current).call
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

  def on_product_create_callbacks(product_id)
    Integrations::Swiver::Flows::SyncProduct.new(Apartment::Tenant.current).send_to_swiver(product_id)
  end

  def on_product_update_callbacks(product_id); end

  def on_customer_create_callbacks(customer_id)
    Integrations::Swiver::Flows::SyncCustomer.new(Apartment::Tenant.current).send_to_swiver(customer_id)
  end

  def on_customer_update_callbacks(customer_id); end

  def on_production_create_callbacks(production_id)
    company = Company.find_by(subdomain: Apartment::Tenant.current)
    settings = company&.settings
    return unless settings && connection_warehouse['stock_flow'] == true

    leanios_production = Production.find_by(id: production_id)
    return unless leanios_production

    sync = Integrations::Swiver::Flows::SyncProductionToSwiver.new(Apartment::Tenant.current)

    if settings['production_auto_sync_final_products_stock'] == true
      sync.sync_in_transaction(production_id)
    end

    if settings['production_auto_sync_raw_material_stock'] == true
      sync.sync_out_transaction(production_id)
    end
    return if settings['production_auto_sync_final_products_stock'] || settings['production_auto_sync_raw_material_stock']

    Rails.logger.info 'Skipped SyncProductionToSwiver: both sync settings are disabled'
  end

  def on_production_update_callbacks(production_id)
    company = Company.find_by(subdomain: Apartment::Tenant.current)
    settings = company&.settings
    return unless settings && connection_warehouse['stock_flow'] == true

    leanios_production = Production.find_by(id: production_id)
    return unless leanios_production

    sync = Integrations::Swiver::Flows::SyncProductionToSwiver.new(Apartment::Tenant.current)

    if settings['production_auto_sync_final_products_stock'] ||
       settings['production_auto_sync_raw_material_stock']

      sync.update_swiver_documents(production_id)

      Rails.logger.info "Production ##{production_id} updated → Swiver documents updated"
    else
      Rails.logger.info 'Skipped Swiver update on production update: sync disabled in settings'
    end
  end

  def on_deliverynote_create_callbacks(delivery_note_id)
    return unless connection_warehouse['deliverynote_flow'] == true

    Integrations::Swiver::Flows::SyncDeliveryNoteToSwiver.new(Apartment::Tenant.current).sync_deliverynote_to_swiver(delivery_note_id)
  end

  def on_deliverynote_update_callbacks(delivery_note_id)
    return unless connection_warehouse['deliverynote_flow'] == true

    delivery_note = DeliveryNote.find_by(id: delivery_note_id)
    return if delivery_note&.foreign_id.blank?

    Integrations::Swiver::Flows::SyncDeliveryNoteToSwiver.new(Apartment::Tenant.current).update_deliverynote_in_swiver(delivery_note, delivery_note.transactions.where(transaction_type: 'out'))
  end

  def on_transaction_create_callbacks(transaction_id)
    leanios_transaction = Transaction.find_by(id: transaction_id)
    return unless leanios_transaction
    return if %w[Production DeliveryNote].include?(leanios_transaction.transactionable_type)

    return unless connection_warehouse['transaction_flow'] == true
    return unless finished_product_warehouse_id.present? && leanios_transaction.warehouse_id == finished_product_warehouse_id

    Integrations::Swiver::Flows::SyncTransactionToSwiver.new(Apartment::Tenant.current).sync(transaction_id)
  end

  def on_transaction_update_callbacks(transaction_id)
    leanios_transaction = Transaction.find_by(id: transaction_id)
    return unless leanios_transaction
    return if %w[Production DeliveryNote].include?(leanios_transaction.transactionable_type)

    return unless connection_warehouse['transaction_flow'] == true
    return unless finished_product_warehouse_id.present? && leanios_transaction.warehouse_id == finished_product_warehouse_id

    Integrations::Swiver::Flows::SyncTransactionToSwiver.new(Apartment::Tenant.current).update_swiver_documents(transaction_id)
  end

  # def on_order_update_callbacks(order_id)
  #   Integrations::Swiver::Flows::SyncOrder.new(Apartment::Tenant.current).send_to_swiver(order_id)
  # end

  def on_supplier_create_callbacks(supplier)
    Integrations::Swiver::Flows::SyncSupplier.new(Apartment::Tenant.current).send_supplier_to_swiver(supplier)
  end

  def on_supplier_update_callbacks(supplier)
    return if supplier&.foreign_id.blank?

    Integrations::Swiver::Flows::SyncSupplier.new(Apartment::Tenant.current).update_supplier_in_swiver(supplier)
  end
end
