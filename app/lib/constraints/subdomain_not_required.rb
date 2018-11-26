module Constraints
  class SubdomainNotRequired
    def self.matches?(request)
      request.subdomain.blank? || request.subdomain == 'www' || request.subdomain.include?('.')
    end
  end
end
