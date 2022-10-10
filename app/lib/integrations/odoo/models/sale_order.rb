module Integrations
  module Odoo
    module Models
      class SaleOrder < Base
        ATTRIBUTES = %w[id name partner_id order_line validity_date commitment_date state].freeze
        attr_accessor(*ATTRIBUTES)

        def self.object_name
          'sale.order'
        end

        def self.all(filters = ['state', '=', 'sale'])
          result = client.query_model_request(object_name, 'search_read', [filters], { fields: ATTRIBUTES })
          result.map { |odoo_order| new(odoo_order) }
        end

        def order_lines
          SaleOrderLine.all(['id', '=', order_line])
        end
      end
    end
  end
end
