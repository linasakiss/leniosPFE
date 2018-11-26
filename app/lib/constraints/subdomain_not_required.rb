module Constraints
  class SubdomainNotRequired
    def self.matches?(request)
      request.subdomain.blank? || request.subdomain == 'www' || request.subdomain == 'bivision-stage'
    end
  end
end
