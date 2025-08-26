module Integrations
  module Swiver
    module Flows
      class Base
        def initialize(company_subdomain, user_id = nil)
          @company = Company.find_by!(subdomain: company_subdomain)
          @user_id = user_id
          Apartment::Tenant.switch!(company_subdomain)
        end

        private

        def swiver_integration
          ::Swiver.active&.first
        end

        def api_key
          swiver_integration&.api_key
        end
      end
    end
  end
end
