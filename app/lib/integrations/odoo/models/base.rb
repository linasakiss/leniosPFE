module Integrations
  module Odoo
    module Models
      class Base
        include ActiveModel::Model

        def self.object_name
          raise 'object_name of odoo Not definded in the model'
        end

        def attributes
          try(:object_attributes) || self.class::ATTRIBUTES || self::ATTRIBUTES
        end

        def self.attributes
          method_defined?(:object_attributes) ? self&.object_attributes : self::ATTRIBUTES
        end

        def client
          @client ||= Integrations::Odoo::Client.new(odoo_integration.url, odoo_integration.db, odoo_integration.username, odoo_integration.password, odoo_integration)
        end

        def self.client
          @client ||= Integrations::Odoo::Client.new(odoo_integration.url, odoo_integration.db, odoo_integration.username, odoo_integration.password)
        end

        def odoo_integration
          @odoo_integration ||= @integration || ::Odoo.last
        end

        def self.odoo_integration
          @odoo_integration ||= ::Odoo.last
        end

        def self.find(id)
          result = client.query_model_request(object_name, 'search_read', [['id', '=', id]], { fields: attributes, 'context': { 'lang': odoo_integration.language } })
          new(result.first) if result.any?
        end

        def self.find_or_create_by(params)
          instance = where(params)&.first
          instance || find(create(params))
        end

        def reload
          result = self.class.find id
          result if result
        end

        def self.where_ids(id)
          result = client.query_model_request(object_name, 'search_read', [['id', '=', id]], { fields: attributes, limit: 100, 'context': { 'lang': odoo_integration.language } })
          result.map { |instance| new(instance) }
        end

        def self.create(params)
          client.create_model_request(object_name, params)
        end

        def self.delete_where_ids(ids)
          client.delete_model_request(object_name, ids)
        end

        def destroy
          client.delete_model_request(self.class.object_name, id)
        end

        def update(params = {})
          client.update_model_request(self.class.object_name, id, params)
        end

        def self.where(params)
          filters = params.map { |k, v| [k.to_s, '=', v] }
          result = client.query_model_request(object_name, 'search_read', filters, { fields: attributes, 'context': { 'lang': odoo_integration.language } })
          result.map { |instance| new(instance) }
        end

        def where(params)
          filters = params.map { |k, v| [k.to_s, '=', v] }
          result = client.query_model_request(object_name, 'search_read', filters, { fields: attributes, 'context': { 'lang': odoo_integration.language } })
          result.map { |instance| self.class.new(instance) }
        end

        def self.find_by(params)
          where(params).first
        end

        def self.list_fields
          client.model_fields_request(object_name)
        end
      end
    end
  end
end
