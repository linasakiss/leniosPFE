module Integrations
  module Swiver
    module Flows
      class SyncOrderToLeanios < Base
        def sync_from_swiver(swiver_order_id)
          Apartment::Tenant.switch!(@company.subdomain)

          leanios_order = fetch_leanios_order(swiver_order_id)

          if leanios_order
            Rails.logger.info "Order already exists in Leanios: #{leanios_order.reference}"
          else
            swiver_order = Integrations::Swiver::Document.find(api_key, swiver_order_id)
            Rails.logger.info "Swiver Order: #{swiver_order}"

            sync_customer(swiver_order)

            swiver_order.document_lines.each do |line|
              sync_product(line)
            end

            customer = ::Customer.find_by(foreign_id: swiver_order.contact['id'])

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
              product = ::Product.find_by(foreign_id: line['product']['id'])

              ::DemandLineItem.create!(
                order_id: leanios_order.id,
                product_id: product&.id,
                quantity: line['qty'].to_f,
                status: 'open',
                duedate: swiver_order.date,
                total_sell_price: line['unit_price'].to_f * line['qty'].to_f,
                data: { unit_sell_price: line['unit_price'].to_f }
              )
              Rails.logger.info "✅ Created DemandLineItem for Product ID: #{product&.id}"
            end

            Rails.logger.info "✅ Created Leanios Order with ID: #{leanios_order.id}"
          end
          leanios_order
        end

        private

        def fetch_leanios_order(swiver_order_id)
          Order.where(foreign_id: swiver_order_id).first
        end

        def sync_customer(swiver_order)
          leanios_customer = ::Customer.find_by(foreign_id: swiver_order.contact['id'])

          if leanios_customer
            Rails.logger.info "Customer already exists in Leanios: #{leanios_customer.name}"
          else
            customer_params = {
              foreign_id: swiver_order.contact['id'],
              name: swiver_order.contact['name'],
              email: swiver_order.contact['email'],
              telephone: swiver_order.contact['phone1'],
              reference: swiver_order.contact['reference'],
              contact_name: swiver_order.contact['company_name']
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

          leanios_product = ::Product.find_by(foreign_id: product_data['id'])

          if leanios_product
            Rails.logger.info "Product already exists in Leanios: #{leanios_product.name}"
          else
            product_params = {
              foreign_id: product_data['id'],
              name: product_data['name'],
              reference: product_data['reference'],
              unit: product_data.dig('unit', 'code'),
              is_final_product: true
            }

            begin
              new_product = ::Product.create(product_params)
              if new_product.persisted?
                Rails.logger.info "Product created in Leanios: #{new_product.name}"
              else
                Rails.logger.error "Failed to create product in Leanios: #{new_product.errors.full_messages.join(', ')}"
              end
            rescue StandardError => e
              Rails.logger.error "Error while creating product in Leanios: #{e.message}"
            end
          end
        end
      end
    end
  end
end
