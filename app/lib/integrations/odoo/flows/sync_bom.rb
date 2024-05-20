module Integrations
  module Odoo
    module Flows
      class SyncBom
        def initialize(company)
          @company = company
        end

        def call(leanios_product, odoo_product, bom_id = nil)
          sync_bom_to_leanios(leanios_product, odoo_product, bom_id)
        end

        def sync_bom_to_leanios(leanios_product, odoo_product, bom_id = nil)
          Apartment::Tenant.switch!(@company.subdomain)
          return if leanios_product.nil? || odoo_product.nil?

          if bom_id
            bom = odoo_product&.product_template&.boms&.find { |b| b.id == bom_id }
            sync_bom_items(leanios_product, bom) if bom
          else
            boms = odoo_product&.product_template&.boms
            boms&.each { |bom_item| sync_bom_items(leanios_product, bom_item) }
          end
        end

        private

        def sync_bom_items(leanios_product, bom)
          leanios_bom = leanios_product.boms.find_or_create_by(reference: bom.id)
          leanios_bom.name = bom.code
          leanios_bom.save! if leanios_bom.changed?
          status = if leanios_bom.status == 'active_default'
                     2
                   elsif bom.active
                     1
                   else
                     0
                   end
          leanios_bom.update_columns(status: status, deleted: false)

          bom.bom_lines.each do |bom_line|
            odoo_component = Integrations::Odoo::Models::Product.find(bom_line.product_id[0])

            next if odoo_component.nil? || odoo_component.type == 'consu'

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
