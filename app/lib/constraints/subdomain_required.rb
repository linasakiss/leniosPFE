module Constraints
  class SubdomainRequired
    def self.matches?(request)
      request.subdomain.present? && request.subdomain != 'www' && request.subdomain != 'bivision-stage'
    end
  end
end
