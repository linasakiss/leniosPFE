module Integrations
  module Odoo
    module Models
      # Bill of Material | in leanios we call it product struture or Nomenclature
      class BomLine < Base
        ATTRIBUTES = %w[id product_id product_qty].freeze
        attr_accessor(*ATTRIBUTES)

        def self.where_ids(id)
          result = client.query_model_request(object_name, 'search_read', [['id', '=', id]], { fields: ATTRIBUTES, limit: 100 })
          result.map { |instance| new(instance) }
        end

        def self.object_name
          'mrp.bom.line'
        end
      end
    end
  end
end
