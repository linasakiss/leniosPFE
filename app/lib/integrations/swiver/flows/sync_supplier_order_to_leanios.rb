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
            product = find_or_create_product(line, swiver_supplier_order.currency)
            next unless product

            unit_price = line['unit_price'].to_f
            next if unit_price.zero?

            create_buy_price(product, unit_price, swiver_supplier_order.currency, leanios_supplier)
          end

          Rails.logger.info "Finished syncing Supplier Order #{swiver_supplier_order.id}"
        end

        private

        def float_equal?(num_a, num_b, epsilon = 0.0001)
          return false if num_a.nil? || num_b.nil?

          (num_a.to_f - num_b.to_f).abs < epsilon
        end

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

        def find_or_create_product(line, currency = nil)
          product_data = line['product']
          return nil unless product_data

          manufacturer_ref = product_data['manufacturer_ref']
          internal_ref     = product_data['internal_ref']
          swiver_ref       = product_data['reference']
          swiver_id        = product_data['id']
          line_unit_price  = line['unit_price'].to_f
          product_unit_price = product_data['unit_price'].to_f
          prioritized_reference = manufacturer_ref.presence || internal_ref.presence || swiver_ref.presence

          leanios_product = ::Product.find_by(reference: prioritized_reference) ||
                            ::Product.find_by(foreign_id: swiver_id)

          if leanios_product
            updates = {}
            updates[:reference]  = prioritized_reference if leanios_product.reference.blank? || leanios_product.reference != prioritized_reference
            updates[:foreign_id] = swiver_id if leanios_product.foreign_id.blank? || leanios_product.foreign_id != swiver_id
            if manufacturer_ref.present? && internal_ref.present? && (leanios_product.customer_reference.blank? || leanios_product.customer_reference != internal_ref)
              updates[:customer_reference] = internal_ref
            end
            PaperTrail.request(whodunnit: 'swiver integration (sync supplier_order)') do
              leanios_product.update!(updates) if updates.any?
            end
            Rails.logger.info "Product already exists in Leanios: #{leanios_product.name}"

            create_sell_price(leanios_product, line_unit_price, currency) if line_unit_price.positive?
            return leanios_product
          end

          leanios_product = ::Product.create!(
            foreign_id: product_data['id'],
            reference: prioritized_reference,
            name: product_data['name'],
            unit: product_data.dig('unit', 'code'),
            is_component: true
          )
          leanios_product.update(customer_reference: internal_ref) if manufacturer_ref.present? && internal_ref.present?
          Rails.logger.info "Product created in Leanios: #{leanios_product.name}"

          currency ||= Company.find_by(subdomain: Apartment::Tenant.current)&.settings&.dig('default_currency') || 'TND'

          if product_unit_price.positive? && !float_equal?(line_unit_price, product_unit_price)
            create_sell_price(leanios_product, product_unit_price, currency)
          end

          if product_data['category'].present?
            category_ref = product_data['category']['id'].to_s

            category = ProductCategory.find_by(reference: category_ref)

            category ||= Integrations::Swiver::Flows::SyncCategoryToLeanios
                         .new(Apartment::Tenant.current)
                         .send(:sync_category, product_data['category'])

            if category && !leanios_product.product_categories.exists?(uuid: category.uuid)
              leanios_product.product_categories << category
              Rails.logger.info "Category #{category.name} linked to product #{leanios_product.name}"
            end
          end

          create_sell_price(leanios_product, line_unit_price, currency) if line_unit_price.positive?

          leanios_product
        end

        def create_sell_price(product, unit_price, currency)
          unit_price = unit_price.to_f
          latest_price = product.prices.where(price_type: '1').order(created_at: :desc).first

          if latest_price && float_equal?(latest_price.amount, unit_price)
            Rails.logger.info "Sell price unchanged for #{product.name} (#{unit_price}). Skipping creation."
            return latest_price
          end

          new_price = ::Price.create!(
            product: product,
            amount: unit_price,
            price_type: '1',
            currency: currency || Company.find_by(subdomain: Apartment::Tenant.current)&.settings&.dig('default_currency') || 'TND'
          )

          Rails.logger.info "Sell price created for product #{product.name}: #{unit_price} #{currency}"
          new_price
        end

        def create_buy_price(product, unit_price, currency, supplier)
          ::Price.create!(
            product: product,
            amount: unit_price,
            price_type: '0', # Buy price
            supplier_id: supplier&.id,
            currency: currency || Company.find_by(subdomain: Apartment::Tenant.current)&.settings&.dig('default_currency') || 'TND'
          ).tap do |_price|
            Rails.logger.info "Buy price created for product #{product.name} with supplier #{supplier&.name}: #{unit_price} #{currency}"
          end
        end
      end
    end
  end
end
