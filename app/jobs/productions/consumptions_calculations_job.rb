module Productions
  class ConsumptionsCalculationsJob
    def initialize(subdomain, production_id, new_instance)
      @subdomain = subdomain
      @production_id = production_id
      @new_instance = new_instance
    end

    def perform
      Apartment::Tenant.switch(@subdomain) do
        production = Production.find(@production_id)
        production.calculate_and_save_consumed_articles
        if @new_instance
          Integration.on_create_callbacks(production)
        else
          Integration.on_update_callbacks(production)
        end
      end
    end

    def max_attempts
      5
    end

    def queue_name
      'PRODUCTION_WORKORDERS_STOCK'
    end

    def enqueue(job)
      job.priority = 3
    end
  end
end
