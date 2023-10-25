module Integrations
  module Emqx
    module Endpoints
      module Usernames
        def list_usernames
          request(
            http_method: :get,
            endpoint: 'auth_username'
          )
        end

        def create_username(params)
          request(
            http_method: :post,
            endpoint: 'auth_username',
            params: params.to_json
          )
        end
      end
    end
  end
end
