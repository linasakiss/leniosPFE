module Integrations
  module Quermes
    module Flows
      class PrintLabel
        def initialize(url, endpoint, username, password, params)
          @url = url
          @endpoint = endpoint
          @username = username
          @password = password
          @params = params
        end

        def call
          request(http_method: :post,
                  endpoint: @endpoint,
                  params: @params.to_json)
        end

        private

        def client
          Faraday.new(url: @url) do |http_request|
            http_request.use Faraday::Request::BasicAuthentication, @username, @password if @username.present? && @password.present?
            http_request.request :url_encoded
            http_request.headers['Content-Type'] = 'application/json'
            http_request.adapter Faraday.default_adapter
          end
        end

        def request(http_method:, endpoint:, params: {})
          response = client.public_send(http_method, endpoint, params)
          return false unless response.status == 200

          Oj.load response.body
        end
      end
    end
  end
end
