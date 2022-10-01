module Integrations
  module Odoo
    module Models
      class Base
        include ActiveModel::Model

        def self.object_name
          raise 'object_name of odoo Not definded in the model'
        end

        def attributes
          self.class::ATTRIBUTES
        end

        def self.attributes
          self::ATTRIBUTES
        end

        def client
          @client ||= Integrations::Odoo::Client.new(odoo_integration.url, odoo_integration.db, odoo_integration.username, odoo_integration.password)
        end

        def self.client
          @client ||= Integrations::Odoo::Client.new(odoo_integration.url, odoo_integration.db, odoo_integration.username, odoo_integration.password)
        end

        def odoo_integration
          @odoo_integration ||= ::Odoo.last
        end

        def self.odoo_integration
          @odoo_integration ||= ::Odoo.last
        end

        def self.find(id)
          result = client.query_model_request(object_name, 'search_read', ['id', '=', id], {fields: attributes})
          self.new(result.first) if result.any?
        end

        def self.list_fields
          client.model_fields_request(object_name)
        end
      end
    end
  end
end