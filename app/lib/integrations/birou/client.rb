module Integrations
  module Birou
    class Client
      include Endpoints::Clients

      API_ENDPOINT = 'https://www.birou.tn/en/api/public'.freeze

      attr_reader :oauth_token

      def initialize(oauth_token = nil, company_hash = nil)
        @oauth_token = oauth_token
        @company_hash = company_hash
      end

      def application
        request(
          http_method: :get,
          endpoint: 'application'
        )
      end

      private

      def client
        @client ||= Faraday.new(API_ENDPOINT) do |client|
          client.request :url_encoded
          client.adapter Faraday.default_adapter
          client.headers['Authorization'] = oauth_token.to_s if oauth_token.present?
        end
      end

      def request(http_method:, endpoint:, params: {})
        response = client.public_send(http_method, endpoint, params)
        Oj.load(response.body)
      end
    end
  end
end
