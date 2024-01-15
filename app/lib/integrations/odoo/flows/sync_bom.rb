module Integrations
  module Odoo
    module Flows
      class SyncBom
        def initialize(company)
          @company = company
        end

        def call(leanios_product, odoo_product)
          sync_bom_to_leanios(leanios_product, odoo_product)
        end

        def sync_bom_to_leanios(leanios_product, odoo_product)
          Apartment::Tenant.switch!(@company.subdomain)
          return if leanios_product.nil? || odoo_product.nil?

          # Change the following line when multi BOM in Leanios is available
          boms = odoo_product&.product_template&.boms
          boms.each do |bom|
            next unless bom

            bom.bom_lines.each do |bom_line|
              odoo_component = Integrations::Odoo::Models::Product.all.find(bom_line.product_id[0]).first
              next if odoo_component.nil? || odoo_component.type == 'consu'

              leanios_bom = leanios_product.boms.find_or_create_by(reference: bom.id)
              leanios_bom.update(name: bom.code)
              leanios_component = SyncProduct.new(@company).call(bom_line.product_id[0])

              association = leanios_bom.associations.find_or_initialize_by(final_product_id: leanios_product.id, component_id: leanios_component.id)
              association.proportion = bom_line.product_qty / bom.product_qty
              association.unit = odoo_component.uom_id[1]
              association.save! if association.changed?
            end
          end
        end
      end
    end
  end
end
