class Make < Integration
  validate :validate_app
  store_attributes :connection_paramaters do
    username String, default: 'Create a leanios custom app and add api_key here'
    password String, default: 'Create a leanios custom app and add password here'
  end

  store_attributes :hidden_fields do
    production_created_web_hook_url String, default: ''
    production_updated_web_hook_url String, default: ''
    transaction_created_web_hook_url String, default: ''
    transaction_updated_web_hook_url String, default: ''
    workorder_created_web_hook_url String, default: ''
    workorder_updated_web_hook_url String, default: ''
    order_created_web_hook_url String, default: ''
    order_updated_web_hook_url String, default: ''
    production_destroyed_web_hook_url String, default: ''
    transaction_destroyed_web_hook_url String, default: ''
    workorder_destroyed_web_hook_url String, default: ''
    order_destroyed_web_hook_url String, default: ''
    consumed_article_created_web_hook_url String, default: ''
    consumed_article_updated_web_hook_url String, default: ''
    consumed_article_destroyed_web_hook_url String, default: ''
    association_created_web_hook_url String, default: ''
    association_updated_web_hook_url String, default: ''
    association_destroyed_web_hook_url String, default: ''
    bom_created_web_hook_url String, default: ''
    bom_updated_web_hook_url String, default: ''
    operation_created_web_hook_url String, default: ''
    operation_updated_web_hook_url String, default: ''
    close_workorder_web_hook_url String, default: ''
    waste_created_web_hook_url String, default: ''
    waste_updated_web_hook_url String, default: ''
    waste_destroyed_web_hook_url String, default: ''
    operating_time_created_web_hook_url String, default: ''
    operating_time__updated_web_hook_url String, default: ''
  end

  def validate_app
    app = App.find_by(api_key: username)
    return true if app&.encrypted_password == password

    errors.add(:username, :not_valid)
    false
  end

  def on_update_callbacks(object)
    method_name = "on_#{object.class.name.underscore}_update_callbacks"
    public_send(method_name, object) if respond_to?(method_name)
  end

  def on_destroy_callbacks(object)
    method_name = "on_#{object['class'].underscore}_destroy_callbacks"
    public_send(method_name, object['attributes']) if respond_to?(method_name)
  end

  def on_create_callbacks(object)
    method_name = "on_#{object.class.name.underscore}_create_callbacks"
    public_send(method_name, object) if respond_to?(method_name)
  end

  def on_production_create_callbacks(object)
    # suivis OF
    Faraday.post(production_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: ProductionSerializer }).as_json) if production_created_web_hook_url.present?
    # suivi operating time
    Faraday.post(operating_time_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: ProductionSerializer }).to_json) if operating_time_created_web_hook_url.present?
  end

  def on_production_update_callbacks(object)
    # suivis OF
    Faraday.post(production_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: ProductionSerializer }).as_json) if production_updated_web_hook_url.present?
    # suivis operating time
    Faraday.post(operating_time_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: ProductionSerializer }).to_json) if operating_time_updated_web_hook_url.present?
  end

  def on_production_destroy_callbacks(object)
    Faraday.post(production_destroyed_web_hook_url, object) if production_destroyed_web_hook_url.present?
  end

  def on_workorder_create_callbacks(object)
    Faraday.post(workorder_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: WorkorderSerializer }).as_json) if workorder_created_web_hook_url.present?
  end

  def on_workorder_update_callbacks(object)
    Faraday.post(workorder_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: WorkorderSerializer }).as_json) if workorder_updated_web_hook_url.present?
  end

  def on_workorder_destroy_callbacks(object)
    Faraday.post(workorder_destroyed_web_hook_url, object) if workorder_destroyed_web_hook_url.present?
  end

  def on_transaction_create_callbacks(object)
    Faraday.post(transaction_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: TransactionSerializer }).as_json) if transaction_created_web_hook_url.present?
  end

  def on_transaction_update_callbacks(object)
    Faraday.post(transaction_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: TransactionSerializer }).as_json) if transaction_updated_web_hook_url.present?
  end

  def on_transaction_destroy_callbacks(object)
    Faraday.post(transaction_destroyed_web_hook_url, object) if transaction_destroyed_web_hook_url.present?
  end

  def on_order_create_callbacks(object)
    Faraday.post(order_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: OrderSerializer }).as_json) if order_created_web_hook_url.present?
  end

  def on_order_update_callbacks(object)
    Faraday.post(order_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: OrderSerializer }).as_json) if order_updated_web_hook_url.present?
  end

  def on_order_destroy_callbacks(object)
    Faraday.post(order_destroyed_web_hook_url, object) if order_destroyed_web_hook_url.present?
  end

  def on_consumed_article_create_callbacks(object)
    Faraday.post(consumed_article_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: ConsumedArticleSerializer }).as_json) if consumed_article_created_web_hook_url.present?
  end

  def on_consumed_article_update_callbacks(object)
    Faraday.post(consumed_article_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: ConsumedArticleSerializer }).as_json) if consumed_article_updated_web_hook_url.present?
  end

  def on_consumed_article_destroy_callbacks(object)
    Faraday.post(consumed_article_destroyed_web_hook_url, object) if consumed_article_destroyed_web_hook_url.present?
  end

  def on_association_create_callbacks(object)
    Faraday.post(association_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: AssociationSerializer }).as_json) if association_created_web_hook_url.present?
  end

  def on_association_update_callbacks(object)
    Faraday.post(association_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: AssociationSerializer }).as_json) if association_updated_web_hook_url.present?
  end

  def on_association_destroy_callbacks(object)
    Faraday.post(association_destroyed_web_hook_url, object) if association_destroyed_web_hook_url.present?
  end

  def on_bom_create_callbacks(object)
    Faraday.post(bom_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: BomSerializer }).as_json) if bom_created_web_hook_url.present?
  end

  def on_bom_update_callbacks(object)
    Faraday.post(bom_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: BomSerializer }).to_json) if bom_updated_web_hook_url.present?
  end

  def on_operation_create_callbacks(object)
    Faraday.post(operation_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: OperationSerializer }).as_json) if operation_created_web_hook_url.present?
  end

  def on_operation_update_callbacks(object)
    Faraday.post(operation_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: OperationSerializer }).to_json) if operation_updated_web_hook_url.present?
  end

  def on_close_workorder_callbacks(object)
    Faraday.post(close_workorder_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: WorkorderSerializer }).as_json) if close_workorder_web_hook_url.present?
  end

  def on_waste_create_callbacks(object)
    Faraday.post(waste_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: WasteSerializer }).to_json) if waste_created_web_hook_url.present?
  end

  def on_waste_update_callbacks(object)
    Faraday.post(waste_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: WasteSerializer }).to_json) if waste_updated_web_hook_url.present?
  end

  def on_waste_destroyed_callbacks(object)
    Faraday.post(waste_destroyed_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: WasteSerializer }).to_json) if waste_destroyed_web_hook_url.present?
  end
end
