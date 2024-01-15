module Integrations
  module Odoo
    module Models
      class ManufacturingOrder < Base
        ATTRIBUTES = %w[id name product_id product_qty qty_producing state date_planned_start move_raw_ids scrap_ids move_raw_ids bom_id].freeze
        attr_accessor(*ATTRIBUTES)

        def product
          Product.find(product_id[0])
        end

        def self.all(filters = ['state', '=', %w[confirmed progress]])
          result = client.query_model_request(object_name, 'search_read', [filters], { fields: ATTRIBUTES })
          result.map { |instance| new(instance) }
        end

        def self.object_name
          'mrp.production'
        end

        def move_raws
          StockMove.where_ids(move_raw_ids)
        end

        def bom
          Integrations::Odoo::Models::Bom.all.select { |bom| bom.id == bom_id[0] }
        end
      end
    end
  end
end
