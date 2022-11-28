module Productions
  class GoalsCalculationsJob
    def initialize(subdomain, production_id)
      @subdomain = subdomain
      @production_id = production_id
    end

    def perform
      Apartment::Tenant.switch(@subdomain) do
        production = Production.find(@production_id)
        production.calculate_goals_current_achievement
      end
    end

    def max_attempts
      5
    end

    def queue_name
      'GOALS_CALCULATIONS'
    end

    def enqueue(job)
      job.priority = 5
    end
  end
end
