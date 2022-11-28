module Productions
  class CompanyAutomationJob
    def initialize(subdomain, production_id)
      @subdomain = subdomain
      @production_id = production_id
    end

    def perform
      Apartment::Tenant.switch(@subdomain) do
        production = Production.find(@production_id)
        production.apply_company_automation_settings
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
