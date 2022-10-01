module Integrations
  module Odoo
    module Models
      class ManufacturingOrder < Base
        ATTRIBUTES = %w[id name product_id product_qty qty_producing date_planned_start move_raw_ids]
        attr_accessor *ATTRIBUTES

        def product
          Product.find(product_id[0])
        end

        def self.all(filters = ['state', '=', ['confirmed', 'progress']])
          result = client.query_model_request(object_name, 'search_read', filters, {fields: ATTRIBUTES})
          result.map {|instance| new(instance) }
        end

        def update(params = {})
          result = client.update_model_request(self.class.object_name, id, params)
        end

        def self.object_name
          'mrp.production'
        end

        # def order_lines
        #   SaleOrderLine.all(['id', '=', order_line])
        # end
      end
    end
  end
end