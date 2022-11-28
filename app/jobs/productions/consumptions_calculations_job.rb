module Productions
  class ConsumptionsCalculationsJob
    def initialize(subdomain, production_id, saved_changes)
      @subdomain = subdomain
      @production_id = production_id
      @saved_changes = saved_changes
    end

    def perform
      Apartment::Tenant.switch(@subdomain) do
        production = Production.find(@production_id)
        production.calculate_and_save_consumed_articles(@saved_changes)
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
