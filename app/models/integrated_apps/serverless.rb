class Serverless < Integration
  store_attributes :connection_paramaters do
    bom_updated_web_hook_url String, default: ''
    association_created_web_hook_url String, default: ''
    association_updated_web_hook_url String, default: ''
    association_destroyed_web_hook_url String, default: ''
    operation_created_web_hook_url String, default: ''
    operation_updated_web_hook_url String, default: ''
    production_created_web_hook_url String, default: ''
    production_updated_web_hook_url String, default: ''
    production_destroyed_web_hook_url String, default: ''
    waste_created_web_hook_url String, default: ''
    waste_updated_web_hook_url String, default: ''
    operating_time_created_web_hook_url String, default: ''
    operating_time_updated_web_hook_url String, default: ''
    real_time_stock_check_web_hook_url String, default: ''
    authorization String, default: ''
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
    method_name = "on_#{object['class'].underscore}_destroy_callbacks"
    public_send(method_name, object['attributes']) if respond_to?(method_name)
  end

  def headers
    { 'Authorization' => authorization.to_s, 'Content-Type' => 'application/json', tenant_name: Apartment::Tenant.current }
  end

  def on_bom_update_callbacks(object)
    Faraday.post(bom_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: BomSerializer }).to_json, headers) if bom_updated_web_hook_url.present?
  end

  def on_association_create_callbacks(object)
    Faraday.post(association_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: AssociationSerializer }).to_json, headers) if association_created_web_hook_url.present?
  end

  def on_association_update_callbacks(object)
    Faraday.post(association_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: AssociationSerializer }).to_json, headers) if association_updated_web_hook_url.present?
  end

  def on_association_destroy_callbacks(object)
    Faraday.post(association_destroyed_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: AssociationSerializer }).to_json, headers) if association_destroyed_web_hook_url.present?
  end

  def on_operation_create_callbacks(object)
    Faraday.post(operation_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: OperationSerializer }).to_json, headers) if operation_created_web_hook_url.present?
  end

  def on_operation_update_callbacks(object)
    Faraday.post(operation_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: OperationSerializer }).to_json, headers) if operation_updated_web_hook_url.present?
  end

  def on_production_create_callbacks(object)
    Faraday.post(production_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: ProductionSerializer }).to_json, headers) if production_created_web_hook_url.present?
    # Faraday.post(operating_time_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: ProductionSerializer }).to_json, headers) if operating_time_created_web_hook_url.present?
  end

  def on_production_update_callbacks(object)
    Faraday.post(production_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: ProductionSerializer }).to_json, headers) if production_updated_web_hook_url.present?
    Faraday.post(operating_time_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: ProductionSerializer }).to_json, headers) if operating_time_updated_web_hook_url.present?
  end

  def on_production_destroy_callbacks(object)
    Faraday.post(production_destroyed_web_hook_url, object, headers) if production_destroyed_web_hook_url.present?
  end

  def on_waste_create_callbacks(object)
    Faraday.post(waste_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: WasteSerializer }).to_json, headers) if waste_created_web_hook_url.present?
  end

  def on_waste_update_callbacks(object)
    Faraday.post(waste_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: WasteSerializer }).to_json, headers) if waste_updated_web_hook_url.present?
  end

  def on_operating_time_updated_callbacks(object); end

  def on_waste_destroy_callbacks(object); end

  def on_bom_create_callbacks(object); end

  def on_association_create_callbacks(object); end

  def on_workorder_create_callbacks(object); end

  def on_workorder_update_callbacks(object); end

  def on_workorder_destroy_callbacks(object); end

  def on_transaction_create_callbacks(object); end

  def on_transaction_update_callbacks(object); end

  def on_transaction_destroy_callbacks(object); end

  def on_order_create_callbacks(object); end

  def on_order_update_callbacks(object); end

  def on_order_destroy_callbacks(object); end

  def on_consumed_article_create_callbacks(object); end

  def on_consumed_article_update_callbacks(object); end

  def on_consumed_article_destroy_callbacks(object); end

  def real_time_stock_check(product_reference)
    body = { "product_reference": product_reference }
    Faraday.post(real_time_stock_check_web_hook_url, body.to_json, headers) if real_time_stock_check_web_hook_url.present?
  end
end
