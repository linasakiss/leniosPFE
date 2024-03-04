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

          boms = odoo_product&.product_template&.boms
          boms&.each_with_index do |bom, index|
            leanios_bom = if index.zero? && leanios_product.default_bom.present? && leanios_product.default_bom.reference != bom.id # to remove after sync of all product with boms, after creation of product a callback create a default bom(empty without associations) so it will be replaced with this bom
                            leanios_product.default_bom
                          else
                            leanios_product.boms.undeleted_bom.find_or_create_by(reference: bom.id)
                          end

            status = if leanios_bom.status == 'active_default'
                       2
                     elsif bom.active
                       1
                     else
                       0
                     end

            leanios_bom.update(name: bom.code, status: status, reference: bom.id)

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
end
