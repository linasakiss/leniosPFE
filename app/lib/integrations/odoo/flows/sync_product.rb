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

          odoo_product = Integrations::Odoo::Models::Product.find(product) if product.is_a?(Integer)
          leanios_product = Product.find_or_initialize_by(reference: odoo_product&.id.to_s)
          leanios_product.name = odoo_product.name
          leanios_product.code = odoo_product.barcode
          leanios_product.weight = odoo_product.weight
          leanios_product.quantity = odoo_product.qty_available

          if odoo_product.attributes.include?('used_in_bom_count')
            if odoo_product.used_in_bom_count.positive? && odoo_product.bom_count.positive?
              leanios_product.is_semi_finished = true
            elsif odoo_product.bom_count.positive?
              leanios_product.is_final_product = true
            else
              leanios_product.is_component = true
            end
          else
            leanios_product.is_final_product = true
          end

          leanios_product.save if leanios_product.changed?
          update_prices(leanios_product, odoo_product)
          leanios_product
        end

        private

        def update_prices(leanios_product, odoo_product)
          # if odoo_product&.list_price&.positive? && (odoo_product.list_price != leanios_product.sell_price)
          #   leanios_product.add_sell_price(odoo_product.list_price)
          # end
          return unless odoo_product&.standard_price&.positive?

          leanios_product.add_buy_price(odoo_product.standard_price) if odoo_product.standard_price != leanios_product.buy_price && leanios_product.id
        end
      end
    end
  end
end
