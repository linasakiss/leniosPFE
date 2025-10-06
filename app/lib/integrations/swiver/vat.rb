module Integrations
  module Swiver
    class Vat < Client
      ATTRIBUTES = %i[id vat enabled s_id accounting_code].freeze

      ENDPOINT = '/shared/vats'.freeze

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
