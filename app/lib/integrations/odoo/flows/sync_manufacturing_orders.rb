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
            SyncBom.new(@company).call(leanios_product, odoo_product, mo.bom_id[0])
            update_bom_status(leanios_product, mo.bom_id[0])

            order = Order.find_or_initialize_by(reference: mo.id)
            order.internal = true
            order.duedate = mo.date_planned_start
            order.note = mo.name
            order.workorders.any? ? order.workorders.last.update(product: leanios_product, quantity: mo.product_qty, internal: true) : order.workorders.build(product: leanios_product, quantity: mo.product_qty, internal: true)
            order.save if order.changed?
            bom_id = Bom.find_by(reference: mo.bom_id[0])&.id if mo.bom_id
            order.workorders.update(reference: mo.id, bom_reference: mo.bom_id[0], bom_id: bom_id)
          end
        end

        private

        def update_bom_status(leanios_product, bom_id)
          leanios_bom = leanios_product.boms.find_by(reference: bom_id)
          return unless leanios_bom

          leanios_product.boms.undeleted_bom.where.not(status: 'draft').update_all(status: 'active')
          leanios_bom.update_columns(status: 'active_default')
        end
      end
    end
  end
end
