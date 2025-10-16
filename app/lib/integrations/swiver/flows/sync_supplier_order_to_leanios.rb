module Integrations
  module Swiver
    module Flows
      class SyncSupplierOrderToLeanios < Base
        def sync_supplier_order_from_swiver(swiver_supplier_order_id)
          Apartment::Tenant.switch!(@company.subdomain)
          swiver_supplier_order = Integrations::Swiver::Document.find(api_key, swiver_supplier_order_id)
          return unless swiver_supplier_order

          leanios_supplier = find_or_create_supplier(swiver_supplier_order)

          swiver_supplier_order.document_lines.each do |line|
            product = find_or_create_product(line)
            next unless product

            unit_price = line['unit_price'].to_f
            currency   = swiver_supplier_order.currency
            next if unit_price.zero?

            create_buy_price(product, unit_price, currency, swiver_supplier_order.id, leanios_supplier)
          end

          Rails.logger.info "Finished syncing Supplier Order #{swiver_supplier_order.id}"
        end

        private

        def find_or_create_supplier(swiver_supplier_order)
          contact = swiver_supplier_order.contact
          leanios_supplier = ::Supplier.find_by(reference: contact['reference']) ||
                             ::Supplier.find_by(foreign_id: contact['id'])

          if leanios_supplier
            updates = {}
            updates[:reference]  = contact['reference'] if leanios_supplier.reference.blank?
            updates[:foreign_id] = contact['id'] if leanios_supplier.foreign_id.blank?
            leanios_supplier.update!(updates) if updates.any?
            Rails.logger.info "Supplier already exists in Leanios: #{leanios_supplier.name}"
            leanios_supplier
          else
            new_supplier = ::Supplier.create!(
              foreign_id: contact['id'],
              reference: contact['reference'],
              name: contact['company_name'],
              email: contact['email'],
              telephone: contact['phone1'],
              contact_name: contact['name']
            )
            Rails.logger.info "Supplier created in Leanios: #{new_supplier.name}"
            new_supplier
          end
        end

        def find_or_create_product(line)
          product_data = line['product']
          return nil unless product_data

          manufacturer_ref = product_data['manufacturer_ref']
          internal_ref     = product_data['internal_ref']
          swiver_ref       = product_data['reference']
          swiver_id        = product_data['id']

          prioritized_reference = manufacturer_ref.presence || internal_ref.presence || swiver_ref.presence

          leanios_product = ::Product.find_by(reference: prioritized_reference)
          leanios_product ||= ::Product.find_by(foreign_id: swiver_id)
          leanios_product ||= ::Product.find_by(name: product_data['name'])

          if leanios_product
            updates = {}
            updates[:reference]  = prioritized_reference if leanios_product.reference.blank? || leanios_product.reference != prioritized_reference
            updates[:foreign_id] = swiver_id if leanios_product.foreign_id.blank? || leanios_product.foreign_id != swiver_id
            leanios_product.update!(updates) if updates.any?
            Rails.logger.info "Product already exists in Leanios: #{leanios_product.name}"
            leanios_product
          else
            new_product = ::Product.create!(
              foreign_id: product_data['id'],
              reference: prioritized_reference,
              name: product_data['name'],
              unit: product_data.dig('unit', 'code'),
              is_component: true
            )
            Rails.logger.info "Product created in Leanios: #{new_product.name}"
            new_product
          end
        end

        def create_buy_price(product, unit_price, currency, source_id, supplier)
          ::Price.create!(
            product: product,
            amount: unit_price,
            price_type: '0', # Buy price
            supplier_id: supplier&.id,
            source_type: 'SupplierOrder',
            source_id: source_id,
            currency: currency
          ).tap do |_price|
            Rails.logger.info "Buy price created for product #{product.name} with supplier #{supplier&.name}: #{unit_price} #{currency}"
          end
        end
      end
    end
  end
end
