module Integrations
  class OnCloseWorkorderCallbacksJob
    def initialize(subdomain, integration_id, model_name, model_id)
      @subdomain = subdomain
      @integration_id = integration_id
      @model = model_name.constantize.find(model_id)
    end

    def perform
      Apartment::Tenant.switch(@subdomain) do
        integration = Integration.find(@integration_id)
        integration.on_close_workorder_callbacks(@model)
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
