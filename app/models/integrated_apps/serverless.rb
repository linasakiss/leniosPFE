class Serverless < Integration
  store_attributes :connection_paramaters do
    bom_updated_web_hook_url String, default: ''
    association_updated_web_hook_url String, default: ''
    operation_created_web_hook_url String, default: ''
    operation_updated_web_hook_url String, default: ''
    authorization String, default: ''
  end

  def on_update_callbacks(object)
    public_send("on_#{object.class.to_s.downcase}_update_callbacks", object)
  end

  def on_create_callbacks(object)
    public_send("on_#{object.class.to_s.downcase}_create_callbacks", object)
  end

  def headers
    { 'Authorization' => authorization.to_s, 'Content-Type' => 'application/json' }
  end

  def on_bom_update_callbacks(object)
    Faraday.post(bom_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: BomSerializer }).to_json, headers) if bom_updated_web_hook_url.present?
  end

  def on_association_update_callbacks(object)
    Faraday.post(association_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: AssociationSerializer }).to_json, headers) if association_updated_web_hook_url.present?
  end

  def on_operation_create_callbacks(object)
    Faraday.post(operation_created_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: OperationSerializer }).to_json, headers) if operation_created_web_hook_url.present?
  end

  def on_operation_update_callbacks(object)
    Faraday.post(operation_updated_web_hook_url, ActiveModelSerializers::SerializableResource.new(object, { serializer: OperationSerializer }).to_json, headers) if operation_updated_web_hook_url.present?
  end
end
