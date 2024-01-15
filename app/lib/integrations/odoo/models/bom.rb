module Integrations
  module Odoo
    module Models
      # Bill of Material | in leanios we call it product struture or Nomenclature
      class Bom < Base
        ATTRIBUTES = %w[id product_tmpl_id code bom_line_ids product_qty active].freeze
        attr_accessor(*ATTRIBUTES)

        def self.where_product_template(product_id)
          result = client.query_model_request(object_name, 'search_read', [['product_tmpl_id', '=', product_id]], { fields: ATTRIBUTES })
          result.map { |instance| new(instance) }
        end

        def bom_lines
          BomLine.where_ids(bom_line_ids)
        end

        def product_ids
          bom_lines.map { |bom_line| bom_line.product_id[0] }
        end

        def self.all(filters = ['active', '=', [false, true]])
          result = client.query_model_request(object_name, 'search_read', [filters], { fields: ATTRIBUTES })
          result.map { |instance| new(instance) }
        end

        def self.object_name
          'mrp.bom'
        end
      end
    end
  end
end
