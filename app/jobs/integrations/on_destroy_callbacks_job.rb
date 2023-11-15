module Integrations
  class OnDestroyCallbacksJob
    def initialize(subdomain, integration_id, instance)
      @subdomain = subdomain
      @integration = Integration.find(integration_id)
      @instance = serialize_instance instance
    end

    def perform
      Apartment::Tenant.switch(@subdomain) do
        @integration.on_destroy_callbacks(@instance)
      end
    end

    def max_attempts
      5
    end

    def queue_name
      "INTEGRATIONS::#{@integration.class.name}::#{@instance['class']}"
    end

    def serialize_instance(instance)
      Object.const_get("#{instance.class.name}Serializer").respond_to?(:as_json) ? ActiveModelSerializers::SerializableResource.new(instance, { serializer: Object.const_get("#{instance.class.name}Serializer") }).as_json : instance.attributes
      {
        'class' => instance.class.name,
        'attributes' => ActiveModelSerializers::SerializableResource.new(instance, { serializer: Object.const_get("#{instance.class.name}Serializer") }).as_json
      }
    end

    def enqueue(job)
      job.priority = 2
    end
  end
end
