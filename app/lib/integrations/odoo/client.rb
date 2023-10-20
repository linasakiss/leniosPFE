require 'xmlrpc/client'

module Integrations
  module Odoo
    class Client
      def initialize(url, db, username, password, integration = nil)
        @url = url
        @db = db
        @username = username
        @password = password
        @integration = integration
      end

      def uid
        @uid ||= @integration&.uid || ::Odoo.last.uid
      end

      attr_reader :url, :db

      def authenticate
        common = XMLRPC::Client.new2("#{@url}/xmlrpc/2/common")
        common.call('authenticate', @db, @username, @password, {})
      end

      def models
        @models ||= XMLRPC::Client.new2("#{@url}/xmlrpc/2/object").proxy
      end

      def query_model_request(object, action, filters = [], params = {})
        models.execute_kw(@db, uid, @password, object, action, [filters], params)
      end

      def create_model_request(object, params = {})
        models.execute_kw(@db, uid, @password, object, 'create', [params])
      end

      def delete_model_request(object, ids)
        models.execute_kw(@db, uid, @password, object, 'unlink', [ids])
      end

      def update_model_request(object, id, params = {})
        models.execute_kw(@db, uid, @password, object, 'write', [[id], params])
      end

      def model_fields_request(object)
        models.execute_kw(@db, uid, @password, object, 'fields_get', [], { 'attributes': %w[string help type] })
      end
    end
  end
end
