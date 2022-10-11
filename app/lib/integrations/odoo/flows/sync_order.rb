module Integrations
  module Odoo
    module Flows
      class SyncOrder
        def initialize(company)
          @company = company
        end

        def call
          sync_order_to_leanios
        end

        def sync_order_to_leanios
          Apartment::Tenant.switch!(@company.subdomain)
          Integrations::Odoo::Models::SaleOrder.all.each do |so|
            sync_order(so)
            so.order_lines.each do |ol|
              leanios_product = SyncProduct.new(@company).call(ol.product_id[0])
              leanios_demandline_item = DemandLineItem.find_or_initialize_by(reference: so.id.to_s + '-' + ol.id.to_s)
              leanios_demandline_item.product_id = leanios_product.id
              leanios_demandline_item.quantity = ol.product_uom_qty
              leanios_demandline_item.order_id = sync_order(so).id
              leanios_demandline_item.duedate = so.commitment_date if so.commitment_date.present?
              leanios_demandline_item.unit_sell_price = ol.price_unit
              leanios_demandline_item.save if leanios_demandline_item.changed?
              Workorder.find_by(order_id: Order.find_by(note: so.name).id, product_id: leanios_product.id)&.delete if ol.product_uom_qty.zero?
              SyncBom.new(@company).call(leanios_product) if so.odoo_integration.installed_modules.include? 'mrp'
            end
          end
        end

        private

        def sync_order(sale_order)
          leanios_customer = SyncCustomer.new(@company).call(sale_order.partner_id[0])
          Order.find_or_initialize_by(reference: sale_order.id) do |order|
            order.internal = false
            order.customer_id = leanios_customer.id
            order.duedate = sale_order.commitment_date || Time.zone.today + 7.days
            order.note = sale_order.name
            order.save if order.changed?
          end
        end
      end
    end
  end
end
