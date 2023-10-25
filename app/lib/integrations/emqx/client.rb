module Integrations
  module Emqx
    class Client
      include Endpoints::Usernames

      HOST_URL = 'https://emqx-dashboard.leanios.com/api/v4/'.freeze

      def initialize(username, password)
        @username = username || ENV.fetch('MQTT_USERNAME')
        @password = password || ENV.fetch('MQTT_PASSWORD')
      end

      private

      def client
        Faraday.new(url: HOST_URL) do |http_request|
          http_request.use Faraday::Request::BasicAuthentication, @username, @password # or http_request.request :basic_auth, @username, @password
          http_request.request :url_encoded
          http_request.headers['Content-Type'] = 'application/json'
          http_request.adapter Faraday.default_adapter
        end
      end

      def request(http_method:, endpoint:, params: {})
        response = client.public_send(http_method, endpoint, params)
        response.status == 200 ? Oj.load(response.body) : response.body
      end
    end
  end
end
