module Integrations
  module Odoo
    module Models
      class Quotation < Base
        ATTRIBUTES = %w[id name state product_id product_uom_qty price_unit].freeze
        attr_accessor(*ATTRIBUTES)

        def self.object_name
          'sale.order.line'
        end
      end
    end
  end
end
