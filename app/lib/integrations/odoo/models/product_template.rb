module Integrations
  module Odoo
    module Models
      class ProductTemplate < Base
        ATTRIBUTES = %w[id name barcode weight qty_available standard_price list_price bom_count used_in_bom_count uom_id type].freeze
        attr_accessor(*ATTRIBUTES)

        def self.object_attributes
          if odoo_integration&.installed_modules&.include?('mrp')
            %w[id name barcode weight qty_available standard_price list_price bom_count used_in_bom_count uom_id type]
          else
            %w[id name barcode weight qty_available standard_price list_price uom_id type]
          end
        end

        def object_attributes
          if odoo_integration&.installed_modules&.include?('mrp')
            %w[id name barcode weight qty_available standard_price list_price bom_count used_in_bom_count uom_id type]
          else
            %w[id name barcode weight qty_available standard_price list_price uom_id type]
          end
        end

        def self.object_name
          'product.template'
        end
      end
    end
  end
end
