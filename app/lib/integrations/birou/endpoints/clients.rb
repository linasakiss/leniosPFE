module Integrations
  module Birou
    module Endpoints
      module Clients
        def clients
          request(
            http_method: :get,
            endpoint: "company/#{@company_hash}/clients"
          ).dig('data', 'clients')
        end

        def create_client(params)
          request(
            http_method: :post,
            endpoint: "company/#{@company_hash}/client/new",
            params: params
          )
        end
      end
    end
  end
end
