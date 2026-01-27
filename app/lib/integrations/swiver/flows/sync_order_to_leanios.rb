module Integrations
  module Swiver
    module Flows
      class SyncOrderToLeanios < Base
        def sync_from_swiver(swiver_order_id)
          Apartment::Tenant.switch!(@company.subdomain)

          swiver_order = Integrations::Swiver::Document.find(api_key, swiver_order_id)
          leanios_order = fetch_leanios_order(swiver_order)
          customer = sync_customer(swiver_order)
          currency = resolve_currency(swiver_order)

          if leanios_order
            Rails.logger.info "Order already exists in Leanios: #{leanios_order.reference}"

            if leanios_order.customer_id != customer&.id
              leanios_order.update!(customer_id: customer.id)
              Rails.logger.info "🔄 Updated Leanios order customer to #{customer.name}"
            end

            sync_demand_line_items(leanios_order, swiver_order, currency)
          else
            leanios_order = ::Order.create!(
              customer_id: customer&.id,
              reference: swiver_order.reference,
              foreign_id: swiver_order.id,
              duedate: swiver_order.delivery_date.presence || swiver_order.date,
              step: 'pending',
              note: ActionView::Base.full_sanitizer.sanitize(swiver_order.notes.to_s) || '',
              priority: nil
            )

            swiver_order.document_lines.each do |line|
              create_demand_line_item(leanios_order, line, swiver_order, currency)
            end

            Rails.logger.info "✅ Created Leanios Order with ID: #{leanios_order.id}"
          end

          leanios_order
        end

        private

        def resolve_currency(swiver_order)
          return swiver_order.currency if swiver_order.currency.present?

          last_price_currency = swiver_order&.order&.demand_line_items&.last&.price&.currency
          return last_price_currency if last_price_currency.present?

          company_currency = Company.find_by(subdomain: Apartment::Tenant.current)&.settings&.dig('default_currency')
          return company_currency if company_currency.present?

          'TND'
        end

        def float_equal?(num_a, num_b, epsilon = 0.0001)
          return false if num_a.nil? || num_b.nil?

          (num_a.to_f - num_b.to_f).abs < epsilon
        end

        def fetch_leanios_order(swiver_order)
          order = ::Order.find_by(reference: swiver_order.reference) ||
                  ::Order.find_by(foreign_id: swiver_order.id)

          if order
            order.update(foreign_id: swiver_order.id) if order.foreign_id.blank? || order.foreign_id != swiver_order.id
            order.update(reference: swiver_order.reference) if order.reference.blank? || order.reference != swiver_order.reference
          end

          order
        end

        def sync_customer(swiver_order)
          contact = swiver_order.contact
          leanios_customer = ::Customer.find_by(reference: contact['reference']) ||
                             ::Customer.find_by(foreign_id: contact['id'])

          if leanios_customer
            updates = {}
            updates[:foreign_id] = contact['id'] if leanios_customer.foreign_id.blank? || leanios_customer.foreign_id != contact['id']
            updates[:reference]  = contact['reference'] if leanios_customer.reference.blank? || leanios_customer.reference != contact['reference']
            updates[:name]       = contact['company_name'] if contact['company_name'].present? && leanios_customer.name != contact['company_name']

            leanios_customer.update!(updates) if updates.any?
            Rails.logger.info "Customer already exists in Leanios: #{leanios_customer.name}"
            leanios_customer
          else
            ::Customer.create!(
              foreign_id: contact['id'],
              name: contact['company_name'].presence || contact['name'] || 'Unknown Customer',
              email: contact['email'],
              telephone: contact['phone1'],
              reference: contact['reference'],
              contact_name: contact['name']
            ).tap do |c|
              Rails.logger.info "✅ Customer created in Leanios: #{c.name}"
            end
          end
        end

        def sync_product(line, currency)
          product_data = line['product']
          return unless product_data

          manufacturer_ref = product_data['manufacturer_ref'].presence
          internal_ref     = product_data['internal_ref'].presence
          swiver_ref       = product_data['reference'].presence
          swiver_id        = product_data['id']

          line_unit_price = line['unit_price'].to_f if line['unit_price'].present?
          product_unit_price = product_data['unit_price'].to_f if product_data['unit_price'].present?
          resolved_unit_price = if line_unit_price.present? && !float_equal?(line_unit_price, product_unit_price)
                                  line_unit_price
                                else
                                  product_unit_price
                                end

          prioritized_reference = manufacturer_ref || internal_ref || swiver_ref

          leanios_product = ::Product.find_by(reference: prioritized_reference) ||
                            ::Product.find_by(foreign_id: swiver_id)

          if leanios_product
            updates = {}
            updates[:foreign_id] = swiver_id if leanios_product.foreign_id.blank? || leanios_product.foreign_id != swiver_id
            updates[:reference]  = prioritized_reference if leanios_product.reference.blank? || leanios_product.reference != prioritized_reference
            updates[:customer_reference] = internal_ref if manufacturer_ref.present? && internal_ref.present? &&
                                                           (leanios_product.customer_reference.blank? || leanios_product.customer_reference != internal_ref)
            PaperTrail.request(whodunnit: 'swiver integration (sync order)') do
              leanios_product.update!(updates) if updates.any?
            end
            Rails.logger.info "🔄 Updated Product #{leanios_product.name} with #{updates.inspect}" if updates.any?

            update_price_currency(leanios_product, resolved_unit_price, currency) if resolved_unit_price.present?

            leanios_product
          else
            ::Product.create!(
              foreign_id: swiver_id,
              name: product_data['name'],
              reference: prioritized_reference,
              unit: product_data.dig('unit', 'code'),
              is_final_product: true,
              customer_reference: (internal_ref if manufacturer_ref.present?)
            ).tap do |p|
              Rails.logger.info "✅ Product created in Leanios: #{p.name}"

              if product_data['category'].present?
                category_ref = product_data['category']['id'].to_s

                category = ProductCategory.find_by(reference: category_ref)

                category ||= Integrations::Swiver::Flows::SyncCategoryToLeanios.new(Apartment::Tenant.current).send(:sync_category, product_data['category'])

                if category && !p.product_categories.exists?(uuid: category.uuid)
                  p.product_categories << category
                  Rails.logger.info "Category #{category.name} linked to product #{p.name}"
                end
              end

              update_price_currency(p, resolved_unit_price, currency) if resolved_unit_price.present?
            end
          end
        end

        def update_price_currency(product, unit_price, currency)
          resolved_currency = currency.presence || Company.find_by(subdomain: Apartment::Tenant.current)&.settings&.dig('default_currency') || 'TND'
          resolved_currency = resolved_currency.to_s

          price = product.prices.where(price_type: '1').order(created_at: :desc).first

          if price
            if price.currency != resolved_currency
              price.update!(currency: resolved_currency)
              Rails.logger.info "🔄 Updated currency for Price of #{product.name} to #{resolved_currency}"
            else
              Rails.logger.info "Currency already correct for #{product.name}: #{resolved_currency}"
            end
          else
            ::Price.create!(
              product: product,
              amount: unit_price,
              price_type: '1',
              currency: resolved_currency
            )
            Rails.logger.info "✅ Created Price for #{product.name} with currency #{resolved_currency}"
          end
        end

        def sync_demand_line_items(leanios_order, swiver_order, currency)
          existing_lines = leanios_order.demand_line_items.includes(:product).index_by { |d| d.product.foreign_id }
          swiver_product_ids = []

          swiver_order.document_lines.each do |line|
            product = sync_product(line, currency)
            next unless product

            swiver_product_ids << product.foreign_id
            existing_line = existing_lines[product.foreign_id]

            if existing_line
              if (existing_line.quantity - line['qty'].to_f).abs > 0.0001
                existing_line.update!(
                  quantity: line['qty'].to_f,
                  total_sell_price: line['unit_price'].to_f * line['qty'].to_f
                )
                Rails.logger.info "🔄 Updated quantity for Product #{product.name} in Leanios order"
              end
            else
              create_demand_line_item(leanios_order, line, swiver_order, currency)
            end
          end

          leanios_order.demand_line_items.includes(:product).each do |line|
            unless swiver_product_ids.include?(line.product.foreign_id)
              line.destroy
              Rails.logger.info "🗑️ Removed DemandLineItem for Product #{line.product.name} (no longer in Swiver)"
            end
          end
        end

        def create_demand_line_item(leanios_order, line, _swiver_order, currency)
          product = sync_product(line, currency)
          return unless product

          ::DemandLineItem.create!(
            order_id: leanios_order.id,
            product_id: product.id,
            quantity: line['qty'].to_f,
            status: 'open',
            duedate: leanios_order.duedate,
            total_sell_price: line['unit_price'].to_f * line['qty'].to_f,
            data: { unit_sell_price: line['unit_price'].to_f }
          ).tap do |_d|
            Rails.logger.info "✅ Created DemandLineItem for Product #{product.name}"
          end
        end
      end
    end
  end
end
