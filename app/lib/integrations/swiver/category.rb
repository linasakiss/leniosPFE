module Integrations
  module Swiver
    class Category < Client
      ATTRIBUTES = %i[id label model description restriction is_published].freeze

      ENDPOINT = '/shared/categories'.freeze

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
