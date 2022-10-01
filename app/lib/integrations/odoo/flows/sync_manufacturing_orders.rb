module Integrations
  module Odoo
    module Flows
      class SyncManufacturingOrders
        def initialize(company)
          @company = company
        end

        def call
          starting = Process.clock_gettime(Process::CLOCK_MONOTONIC)
          sync_manufacturing_orders_to_leanios
          ending = Process.clock_gettime(Process::CLOCK_MONOTONIC)
          elapsed = ending - starting
          elapsed # => 9.424242424242424 seconds
        end

        def sync_manufacturing_orders_to_leanios
          Apartment::Tenant.switch!(@company.subdomain)
          Integrations::Odoo::Models::ManufacturingOrder.all.each do |mo|
            leanios_product = SyncProduct.new(@company).call(mo.product_id[0])
            SyncBom.new(@company).call(leanios_product)
            Order.find_or_initialize_by(reference: mo.id) do |order|
              order.internal = true
              order.duedate = mo.date_planned_start
              order.note = mo.name
              order.workorders.build(product: product, quantity: mo.product_qty)
              order.save if order.changed?
            end
          end
        end
      end
    end
  end
end