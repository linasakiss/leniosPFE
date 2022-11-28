module Integrations
  class OnUpdateCallbacksJob
    def initialize(subdomain, integration_id, model)
      @subdomain = subdomain
      @integration_id = integration_id
      @model = model
    end

    def perform
      Apartment::Tenant.switch(@subdomain) do
        integration = Integration.find(@integration_id)
        integration.on_update_callbacks(@model)
      end
    end

    def max_attempts
      5
    end

    def queue_name
      'INTEGRATIONS'
    end

    def enqueue(job)
      job.priority = 10
    end
  end
end
