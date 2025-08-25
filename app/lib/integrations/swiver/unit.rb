module Integrations
  module Swiver
    class Unit < Client
      ATTRIBUTES = %i[id code name company count_qty_fields].freeze

      ENDPOINT = '/shared/units'.freeze

      attr_reader(*ATTRIBUTES)

      def initialize(api_key, attrs = {})
        super(api_key)
        attrs.each do |key, value|
          instance_variable_set("@#{key}", value) if ATTRIBUTES.include?(key.to_sym)
        end
      end
    end
  end
end
