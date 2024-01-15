module Integrations
  module Odoo
    module Flows
      class SyncFinishedProductsWithBom
        def initialize(company)
          @company = company
        end

        def call
          sync_finished_products_with_bom_to_leanios
        end

        def sync_finished_products_with_bom_to_leanios
          Apartment::Tenant.switch!(@company.subdomain)
          Integrations::Odoo::Models::Product.all.each do |finished_product|
            next unless finished_product.bom_count.positive? # next if produt has not boms or boms are archived

            leanios_product = SyncProduct.new(@company).call(finished_product.id)
            SyncBom.new(@company).call(leanios_product, finished_product) if leanios_product
          end
        end
      end
    end
  end
end
