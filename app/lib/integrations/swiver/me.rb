module Integrations
  module Swiver
    class Me < Client
      ATTRIBUTES = %i[id user_name api_token type description website company enabled].freeze
      ENDPOINT = '/shared/me'.freeze

      attr_reader(*ATTRIBUTES)

      def initialize(api_key, attrs = {})
        super(api_key)
        attrs.each do |key, value|
          instance_variable_set("@#{key}", value) if ATTRIBUTES.include?(key.to_sym)
        end
      end

      def self.ping(api_key)
        resource = new(api_key)
        response = resource.request(:get, ENDPOINT)
        return nil unless response

        new(api_key, response)
      end

      def self.all(_api_key, _filters = {})
        raise 'Endpoint Not available on Swiver'
      end

      def self.find(_api_key, _id)
        raise 'Endpoint Not available on Swiver'
      end

      def self.create(_api_key, _params)
        raise 'Endpoint Not available on Swiver'
      end

      def self.create_draft(_api_key, _params)
        raise 'Endpoint Not available on Swiver'
      end

      def self.change_state(_api_key, _params)
        raise 'Endpoint Not available on Swiver'
      end

      def self.where(_api_key = nil, _conditions = {})
        raise 'Endpoint Not available on Swiver'
      end
    end
  end
end
