module Integrations
  module Odoo
    module Flows
      class SyncProduct
        def initialize(company)
          @company = company
        end

        def call(product)
          sync_product_to_leanios(product)
        end

        def sync_product_to_leanios(product)
          Apartment::Tenant.switch!(@company.subdomain)
          product = Integrations::Odoo::Models::Product.find(product) if product.is_a?(Integer)
          leanios_product = Product.find_or_create_by(reference: product&.id)
          leanios_product.name = product.name
          leanios_product.code = product.barcode
          leanios_product.weight = product.weight
          leanios_product.quantity = product.qty_available
          if product.used_in_bom_count.positive? && product.bom_count.positive?
            leanios_product.is_final_product = true
          elsif product.bom_count.positive?
            leanios_product.is_final_product = true
          else
            leanios_product.is_component = true
          end
          leanios_product.save if leanios_product.changed?
          leanios_product
        end
      end
    end
  end
end
