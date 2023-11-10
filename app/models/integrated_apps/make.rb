class Make < Integration
  validate :validate_app

  store_attributes :connection_paramaters do
    username String, default: 'Create a leanios custom app and add api_key here'
    password String, default: 'Create a leanios custom app and add password here'
  end

  store_attributes :hidden_fields do
    production_created_updated_web_hook_url String, default: ''
    transaction_created_web_hook_url String, default: ''
    transaction_updated_web_hook_url String, default: ''
    workorder_created_web_hook_url String, default: ''
    workorder_updatedt_web_hook_url String, default: ''
    order_created_web_hook_url String, default: ''
    order_updated_web_hook_url String, default: ''
  end

  def validate_app
    app = App.find_by(api_key: username)
    return true if app&.encrypted_password == password

    errors.add(:username, :not_valid)
    false
  end

  def on_update_callbacks(object)
    public_send("on_#{object.class.to_s.downcase}_update_callbacks", object)
  end

  def on_destroy_callbacks(object)
    public_send("on_#{object.class.to_s.downcase}_destroy_callbacks", object)
  end

  def on_create_callbacks(object)
    public_send("on_#{object.class.to_s.downcase}_create_callbacks", object)
  end

  def on_production_create_callbacks(object)
    Faraday.post(production_created_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: ProductionSerializer }).as_json) if production_created_updated_web_hook_url.present?
  end

  def on_production_destroy_callbacks(object)
    Faraday.post(production_created_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: ProductionSerializer }).as_json) if production_created_updated_web_hook_url.present?
  end

  def on_workorder_create_callbacks(object)
    Faraday.post(workorder_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: WorkorderSerializer }).as_json) if workorder_created_web_hook_url.present?
  end

  def on_workorder_update_callbacks(object)
    Faraday.post(workorder_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: WorkorderSerializer }).as_json) if workorder_updated_web_hook_url.present?
  end

  def on_workorder_destroy_callbacks(object)
    Faraday.post(workorder_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: WorkorderSerializer }).as_json) if workorder_updated_web_hook_url.present?
  end

  def on_transaction_create_callbacks(object)
    Faraday.post(transaction_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: TransactionSerializer }).as_json) if transaction_created_web_hook_url.present?
  end

  def on_transaction_update_callbacks(object)
    Faraday.post(transaction_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: TransactionSerializer }).as_json) if transaction_updated_web_hook_url.present?
  end

  def on_transaction_destroy_callbacks(object)
    Faraday.post(transaction_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: TransactionSerializer }).as_json) if transaction_updated_web_hook_url.present?
  end

  def on_order_create_callbacks(object)
    Faraday.post(order_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: OrderSerializer }).as_json) if order_created_web_hook_url.present?
  end

  def on_order_update_callbacks(object)
    Faraday.post(order_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: OrderSerializer }).as_json) if order_updated_web_hook_url.present?
  end

  def on_order_destroy_callbacks(object)
    Faraday.post(order_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: OrderSerializer }).as_json) if order_updated_web_hook_url.present?
  end
end
