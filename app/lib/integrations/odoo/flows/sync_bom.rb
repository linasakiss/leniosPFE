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
          # Change the following line when multi BOM in Leanios is available
          bom = Integrations::Odoo::Models::Bom.where_product_template(odoo_product.product_template.id).first
          return unless bom

          bom.bom_lines.each do |bom_line|
            odoo_component = Integrations::Odoo::Models::Product.find(bom_line.product_id[0])
            next if odoo_component.nil?
            next if odoo_component.type == 'consu'

            leanios_component = SyncProduct.new(@company).call(bom_line.product_id[0])
            association = Association.find_or_initialize_by(final_product_id: leanios_product.id, component_id: leanios_component.id)
            association.proportion = bom_line.product_qty / bom.product_qty
            association.unit = odoo_component.uom_id[1]
            association.save! if association.changed?
          end
        end
      end
    end
  end
end
