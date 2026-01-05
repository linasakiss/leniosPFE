module Integrations
  module Swiver
    class Document < Client
      ATTRIBUTES = %i[
        id reference state type version contact_label date taxes document_lines state_transitions convert_to currency
        exchange total_amount amount_to_pay contact notes default_amount_to_pay default_total_amount total_amount_ht
        default_total_amount_ht is_converted _qr_code integration_data warehouse document_links unit_price product_description delivery_date
      ].freeze

      ENDPOINT = '/document/'.freeze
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
