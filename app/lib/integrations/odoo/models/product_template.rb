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

        def self.archived(filters = ['active', '=', false])
          result = client.query_model_request(object_name, 'search_read', [filters], { fields: ATTRIBUTES })
          result.map { |instance| new(instance) }
        end

        def self.object_name
          'product.template'
        end

        def boms
          Integrations::Odoo::Models::Bom.all.select { |bom| bom.product_tmpl_id[0] == id }
        end
      end
    end
  end
end
