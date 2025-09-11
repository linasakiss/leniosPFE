module Integrations
  module Swiver
    module Flows
      class SyncOrderToLeanios < Base
        def sync_from_swiver(swiver_order_id)
          Apartment::Tenant.switch!(@company.subdomain)

          swiver_order = Integrations::Swiver::Document.find(api_key, swiver_order_id)
          leanios_order = fetch_leanios_order(swiver_order)

          if leanios_order
            Rails.logger.info "Order already exists in Leanios: #{leanios_order.reference}"
          else
            sync_customer(swiver_order)

            swiver_order.document_lines.each do |line|
              sync_product(line)
            end

            customer = ::Customer.find_by(foreign_id: swiver_order.contact['id']) ||
                       ::Customer.find_by(reference: swiver_order.contact['reference'])

            leanios_order = ::Order.create!(
              customer_id: customer&.id,
              reference: swiver_order.reference,
              foreign_id: swiver_order.id,
              duedate: swiver_order.date,
              step: 'pending',
              note: swiver_order.notes || '',
              priority: nil
            )

            swiver_order.document_lines.each do |line|
              product_data = line['product']
              internal_ref = product_data['internal_ref']
              swiver_ref   = product_data['reference']

              product = ::Product.find_by(reference: internal_ref.presence || swiver_ref) ||
                        ::Product.find_by(foreign_id: product_data['id'])

              if product.nil?
                Rails.logger.error "❌ No matching product found for Swiver product ID #{product_data['id']} (#{swiver_ref})"
                next
              end

              ::DemandLineItem.create!(
                order_id: leanios_order.id,
                product_id: product.id,
                quantity: line['qty'].to_f,
                status: 'open',
                duedate: swiver_order.date,
                total_sell_price: line['unit_price'].to_f * line['qty'].to_f,
                data: { unit_sell_price: line['unit_price'].to_f }
              )

              Rails.logger.info "✅ Created DemandLineItem for Product ID: #{product.id}"
            end

            Rails.logger.info "✅ Created Leanios Order with ID: #{leanios_order.id}"
          end

          leanios_order
        end

        private

        def fetch_leanios_order(swiver_order)
          order = ::Order.find_by(reference: swiver_order.reference) ||
                  ::Order.find_by(foreign_id: swiver_order.id)

          if order
            if order.foreign_id.blank?
              order.update(foreign_id: swiver_order.id)
            elsif order.reference.blank?
              order.update(reference: swiver_order.reference)
            end
          end

          order
        end

        def sync_customer(swiver_order)
          contact = swiver_order.contact
          leanios_customer = ::Customer.find_by(reference: contact['reference']) ||
                             ::Customer.find_by(foreign_id: contact['id'])

          if leanios_customer
            if leanios_customer.foreign_id.blank?
              leanios_customer.update(foreign_id: contact['id'])
            elsif leanios_customer.reference.blank?
              leanios_customer.update(reference: contact['reference'])
            end

            Rails.logger.info "Customer already exists in Leanios: #{leanios_customer.name}"
          else
            customer_params = {
              foreign_id: contact['id'],
              name: contact['company_name'].presence || contact['name'] || 'Unknown Customer',
              email: contact['email'],
              telephone: contact['phone1'],
              reference: contact['reference'],
              contact_name: contact['name']
            }

            begin
              new_customer = ::Customer.create(customer_params)
              if new_customer.persisted?
                Rails.logger.info "Customer created in Leanios: #{new_customer.name}"
              else
                Rails.logger.error "Failed to create customer in Leanios: #{new_customer.errors.full_messages.join(', ')}"
              end
            rescue StandardError => e
              Rails.logger.error "Error while creating customer in Leanios: #{e.message}"
            end
          end
        end

        def sync_product(line)
          product_data = line['product']
          return unless product_data

          internal_ref = product_data['internal_ref']
          swiver_ref   = product_data['reference']

          leanios_product = ::Product.find_by(reference: internal_ref.presence || swiver_ref) ||
                            ::Product.find_by(foreign_id: product_data['id'])

          if leanios_product
            updates = {}
            updates[:foreign_id] = product_data['id'] if leanios_product.foreign_id.blank?
            updates[:reference]  = internal_ref if internal_ref.present? && leanios_product.reference != internal_ref

            if updates.any?
              leanios_product.update(updates)
              Rails.logger.info "Updated Product #{leanios_product.name} with #{updates.inspect}"
            else
              Rails.logger.info "Product already up-to-date in Leanios: #{leanios_product.name}"
            end

            leanios_product
          else
            product_params = {
              foreign_id: product_data['id'],
              name: product_data['name'],
              reference: internal_ref.presence || swiver_ref,
              unit: product_data.dig('unit', 'code'),
              is_final_product: true
            }

            begin
              new_product = ::Product.create(product_params)
              if new_product.persisted?
                Rails.logger.info "Product created in Leanios: #{new_product.name}"
                new_product
              else
                Rails.logger.error "Failed to create product in Leanios: #{new_product.errors.full_messages.join(', ')}"
                nil
              end
            rescue StandardError => e
              Rails.logger.error "Error while creating product in Leanios: #{e.message}"
              nil
            end
          end
        end
      end
    end
  end
end
