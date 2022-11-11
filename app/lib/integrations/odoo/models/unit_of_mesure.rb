module Integrations
  module Odoo
    module Models
      # Bill of Material | in leanios we call it product struture or Nomenclature
      class UnitOfMesure < Base
        ATTRIBUTES = %w[id name category_id active].freeze
        attr_accessor(*ATTRIBUTES)

        def self.all(filters = ['active', '=', true])
          result = client.query_model_request(object_name, 'search_read', [filters], { fields: ATTRIBUTES })
          result.map { |instance| new(instance) }
        end

        def self.object_name
          'uom.uom'
        end
      end
    end
  end
end
