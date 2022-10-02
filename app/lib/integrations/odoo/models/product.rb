module Integrations
  module Odoo
    module Models
      class Product < Base
        ATTRIBUTES = %w[id name barcode weight qty_available standard_price list_price bom_count used_in_bom_count uom_id].freeze
        attr_accessor(*ATTRIBUTES)

        def self.object_name
          'product.template'
        end
      end
    end
  end
end
