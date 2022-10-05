module Integrations
  module Odoo
    module Models
      class SaleOrderLine < Base
        ATTRIBUTES = %w[id state product_id product_uom_qty price_unit].freeze
        attr_accessor(*ATTRIBUTES)

        def self.all(filters = ['state', '=', 'sale'])
          result = client.query_model_request(object_name, 'search_read', [filters], { fields: ATTRIBUTES })
          result.map { |odoo_order_line| new(odoo_order_line) }
        end

        def self.object_name
          'sale.order.line'
        end
      end
    end
  end
end
