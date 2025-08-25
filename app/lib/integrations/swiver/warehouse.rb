module Integrations
  module Swiver
    class Warehouse < Client
      ATTRIBUTES = %i[
        id name last_inventory_date is_default reference active address
      ].freeze

      ENDPOINT = '/shared/warehouses'.freeze

      attr_reader(*ATTRIBUTES)

      def initialize(api_key, attrs = {})
        super(api_key)
        attrs.each do |key, value|
          instance_variable_set("@#{key}", value) if ATTRIBUTES.include?(key.to_sym)
        end
      end

      def self.find(_api_key, _id)
        raise 'Endpoint Not available on Swiver'
      end

      def self.create(_api_key, _params)
        raise 'Endpoint Not available on Swiver'
      end
    end
  end
end
