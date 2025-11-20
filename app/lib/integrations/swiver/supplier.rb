module Integrations
  module Swiver
    class Supplier < Client
      ATTRIBUTES = %i[
        id name phone1 phone2 phone3 type email contact_address registration
        company_name reference enabled debt turnover contact_phones fax integration_data
      ].freeze

      ENDPOINT = '/suppliers/'.freeze

      attr_reader(*ATTRIBUTES)

      def initialize(api_key, attrs = {})
        super(api_key)
        attrs.each do |key, value|
          instance_variable_set("@#{key}", value) if ATTRIBUTES.include?(key.to_sym)
        end
      end

      def self.create(api_key, attributes)
        resource = new(api_key)
        response = resource.request(:post, ENDPOINT, attributes.slice(*ATTRIBUTES).compact)

        if response && response['id']
          new(api_key, response)
        else
          Rails.logger.error "Swiver Supplier Create Failed: #{response&.dig('errors') || response.inspect}"
          nil
        end
      rescue StandardError => e
        Rails.logger.error "Exception while creating supplier in Swiver: #{e.message}"
        nil
      end

      def self.update(api_key, customer_id, updates)
        resource = new(api_key)
        response = resource.request(:put, "#{ENDPOINT}#{customer_id}", updates.slice(*ATTRIBUTES).compact)
        return nil unless response && response['data']

        new(api_key, response['data'])
      end
    end
  end
end
