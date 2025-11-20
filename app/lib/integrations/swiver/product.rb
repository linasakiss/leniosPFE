module Integrations
  module Swiver
    class Product < Client
      ATTRIBUTES = %i[
        id name description unit_price category model restriction
        short_description long_description stock_value_price last_value_price
        vat enabled has_serial_number brand unit product_price_list taxes
        bar_codes allow_empty_stock internal_ref manufacturer_ref reference integration_data
      ].freeze

      ENDPOINT = '/products/'.freeze

      attr_reader(*ATTRIBUTES)

      def initialize(api_key, attrs = {})
        super(api_key)
        attrs.each do |key, value|
          next unless key.respond_to?(:to_sym)

          key_sym = key.to_sym
          instance_variable_set("@#{key_sym}", value) if ATTRIBUTES.include?(key_sym)
        end
      end
    end
  end
end
