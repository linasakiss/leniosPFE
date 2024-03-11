module Integrations
  module Odoo
    module Flows
      class SyncManufacturingOrders
        def initialize(company)
          @company = company
        end

        def call
          sync_manufacturing_orders_to_leanios
        end

        def sync_manufacturing_orders_to_leanios
          Apartment::Tenant.switch!(@company.subdomain)
          Integrations::Odoo::Models::ManufacturingOrder.all.each do |mo|
            leanios_product = SyncProduct.new(@company).call(mo.product_id[0])
            odoo_product = Integrations::Odoo::Models::Product.find(mo.product_id[0])
            SyncBom.new(@company).call(leanios_product, odoo_product)

            Order.find_or_initialize_by(reference: mo.id).tap do |order|
              order.internal = true
              order.duedate = mo.date_planned_start
              order.note = mo.name
              order.workorders.any? ? order.workorders.last.update(product: leanios_product, quantity: mo.product_qty, internal: true) : order.workorders.build(product: leanios_product, quantity: mo.product_qty, internal: true)
              order.save if order.changed?
              bom_id = Bom.find_by(reference: mo.bom_id[0])&.id
              order.workorders.update(reference: mo.id, bom_reference: mo.bom_id[0], bom_id: bom_id)
            end
          end
        end
      end
    end
  end
end
