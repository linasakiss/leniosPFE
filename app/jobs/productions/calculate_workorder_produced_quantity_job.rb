module Productions
  class CalculateWorkorderProducedQuantityJob
    def initialize(subdomain, production_id)
      @subdomain = subdomain
      @production_id = production_id
    end

    def perform
      Apartment::Tenant.switch(@subdomain) do
        production = Production.find(@production_id)
        total_produced_quantity = production.workorder.productions.where(product_id: production.product_id).sum(:quantity)
        production.workorder.update(produced_quantity: total_produced_quantity)
      end
    end

    def max_attempts
      5
    end

    def queue_name
      'PRODUCTION_WORKORDERS_STOCK'
    end

    def enqueue(job)
      job.priority = 2
    end
  end
end
