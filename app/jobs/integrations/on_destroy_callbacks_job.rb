module Integrations
  class OnDestroyCallbacksJob
    def initialize(subdomain, integration_id, instance)
      @subdomain = subdomain
      @integration = Integration.find(integration_id)
      @instance = serialize_instance instance
    end

    # Since deleting an object takes some time to process, there is a risk that by the time the integration
    # makes its request, the object may already be deleted. To prevent this, the best approach is to serialize
    # the full object and pass it to the Delayed Job during its initialization, instead of just passing the object's ID

    def perform
      Apartment::Tenant.switch(@subdomain) do
        @integration.on_destroy_callbacks(@instance)
      end
    end

    def max_attempts
      5
    end

    def queue_name
      'INTEGRATIONS'
    end

    def serialize_instance(instance)
      instance_attributes = Object.const_get("#{instance.class.name}Serializer").respond_to?(:as_json) ? ActiveModelSerializers::SerializableResource.new(instance, { serializer: Object.const_get("#{instance.class.name}Serializer") }) : instance.attributes
      {
        'class' => instance.class.name,
        'attributes' => instance_attributes.to_json
      }
    end

    def enqueue(job)
      job.priority = 2
    end
  end
end
