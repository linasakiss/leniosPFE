module Integrations
  module Odoo
    module Flows
      class SyncBom
        def initialize(company)
          @company = company
        end

        def call(leanios_product)
          sync_bom_to_leanios(leanios_product)
        end

        def sync_bom_to_leanios(leanios_product)
          Apartment::Tenant.switch!(@company.subdomain)
          # Chamge the following line when multi BOM in Leanios is available
          bom = Integrations::Odoo::Models::Bom.where_product(leanios_product.reference&.to_i).first
          return unless bom

          bom.bom_lines.each do |bom_line|
            association = Association.find_or_initialize_by(final_product_id: leanios_product.id, component_id: SyncProduct.new(@company).call(bom_line.product_id[0]).id)
            association.proportion = bom_line.product_qty
            association.unit = 'pcs'
            association.save if association.changed?
          end
        end
      end
    end
  end
end
