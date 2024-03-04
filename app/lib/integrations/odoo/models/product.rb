module Integrations
  module Odoo
    module Models
      class Product < Base
        ATTRIBUTES = %w[id product_tmpl_id name barcode weight qty_available standard_price list_price bom_count used_in_bom_count uom_id type bom_count bom_ids].freeze
        attr_accessor(*ATTRIBUTES)

        def product_template
          p_template = Integrations::Odoo::Models::ProductTemplate.find(product_tmpl_id[0])
          p_template ||= Integrations::Odoo::Models::ProductTemplate.archived.find { |pr| pr.id == product_tmpl_id[0] }
          p_template
        end

        def uom
          Integrations::Odoo::Models::UnitOfMesure.find(uom_id[0])
        end

        def boms
          Integrations::Odoo::Models::ProductTemplate.find(product_tmpl_id[0])
        end

        def self.object_attributes
          if odoo_integration&.installed_modules&.include?('mrp')
            %w[id product_tmpl_id name barcode weight qty_available standard_price list_price bom_count used_in_bom_count uom_id type]
          else
            %w[id product_tmpl_id name barcode weight qty_available standard_price list_price uom_id type]
          end
        end

        def object_attributes
          if odoo_integration&.installed_modules&.include?('mrp')
            %w[id product_tmpl_id name barcode weight qty_available standard_price list_price bom_count used_in_bom_count uom_id type]
          else
            %w[id product_tmpl_id name barcode weight qty_available standard_price list_price uom_id type]
          end
        end

        def self.all(filters = ['sale_ok', '=', true])
          result = client.query_model_request(object_name, 'search_read', [filters], { fields: ATTRIBUTES })
          result.map { |odoo_product| new(odoo_product) }
        end

        def self.archived(filters = ['active', '=', false])
          result = client.query_model_request(object_name, 'search_read', [filters, ['sale_ok', '=', true]], { fields: ATTRIBUTES })
          result.map { |instance| new(instance) }
        end

        def self.active(filters = ['active', '=', true])
          result = client.query_model_request(object_name, 'search_read', [filters, ['sale_ok', '=', true]], { fields: ATTRIBUTES })
          result.map { |instance| new(instance) }
        end

        def self.object_name
          'product.product'
        end
      end
    end
  end
end
