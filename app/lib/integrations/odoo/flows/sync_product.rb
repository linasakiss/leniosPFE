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

          if product.attributes.include?('used_in_bom_count')
            if product.used_in_bom_count.positive? && product.bom_count.positive?
              leanios_product.is_semi_finished = true
            elsif product.bom_count.positive?
              leanios_product.is_final_product = true
            else
              leanios_product.is_component = true
            end
          else
            leanios_product.is_final_product = true
          end

          leanios_product.save if leanios_product.changed?
          update_prices(leanios_product, product)
          leanios_product
        end

        private

        def update_prices(leanios_product, odoo_product)
          if odoo_product&.list_price&.positive? && (odoo_product.list_price != leanios_product.sell_price)
            leanios_product.add_sell_price(odoo_product.list_price)
          end
          return unless odoo_product&.standard_price&.positive?

          leanios_product.add_buy_price(odoo_product.standard_price) if odoo_product.standard_price != leanios_product.buy_price
        end
      end
    end
  end
end
