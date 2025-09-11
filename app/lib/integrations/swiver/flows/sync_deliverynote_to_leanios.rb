module Integrations
  module Swiver
    module Flows
      class SyncDeliverynoteToLeanios < Base
        def sync_deliverynote_from_swiver(swiver_deliverynote_id)
          Apartment::Tenant.switch!(@company.subdomain)
          swiver_deliverynote = Integrations::Swiver::Document.find(api_key, swiver_deliverynote_id)

          leanios_deliverynote = ::DeliveryNote.find_by(reference: swiver_deliverynote.reference) ||
                                 ::DeliveryNote.find_by(foreign_id: swiver_deliverynote.id)

          if leanios_deliverynote
            if leanios_deliverynote.foreign_id.blank?
              leanios_deliverynote.update(foreign_id: swiver_deliverynote.id)
            elsif leanios_deliverynote.reference.blank?
              leanios_deliverynote.update(reference: swiver_deliverynote.reference)
            end
            Rails.logger.info "DeliveryNote already exists in Leanios: #{leanios_deliverynote.foreign_id || leanios_deliverynote.reference}"
            return leanios_deliverynote
          end

          leanios_production = ::Production.find_by(reference: swiver_deliverynote_id)

          if leanios_production
            Rails.logger.info "Delivery note is related to a Production that already exists in Leanios: #{leanios_production.reference}"
            return leanios_production
          end

          Rails.logger.info "Swiver deliverynote: #{swiver_deliverynote}"
          sync_deliverynote(swiver_deliverynote)
        end

        def sync_deliverynote(swiver_deliverynote)
          warehouse_id = swiver_integration&.connection_warehouse&.[]('finished_product_warehouse_id')

          leanios_deliverynote = ::DeliveryNote.create!(
            note: swiver_deliverynote.reference,
            foreign_id: swiver_deliverynote.id,
            duedate: swiver_deliverynote.date,
            warehouse_id: warehouse_id,
            company_id: @company.id,
            number: ::DeliveryNote.find_number,
            reference: swiver_deliverynote.reference
          )

          transactions = []

          swiver_deliverynote.document_lines.each do |line|
            internal_ref = line.dig('product', 'internal_ref')
            swiver_ref   = line.dig('product', 'reference')

            product = ::Product.find_by(reference: internal_ref.presence || swiver_ref) ||
                      ::Product.find_by(foreign_id: line.dig('product', 'id'))
            product ||= sync_product(line)
            next unless product

            quantity = line['qty'].to_f

            existing_transaction = ::Transaction.find_by(
              transactionable_id: leanios_deliverynote.id,
              transactionable_type: 'DeliveryNote',
              product_id: product.id,
              quantity: quantity
            )

            if existing_transaction
              Rails.logger.info "Transaction already exists for product #{product.name}, quantity #{quantity}, and delivery note #{leanios_deliverynote.id}"
              transactions << existing_transaction if existing_transaction.is_a?(::Transaction)
              next
            end

            begin
              transaction_params = {
                transaction_type: :out,
                product_id: product.id,
                quantity: quantity,
                warehouse_id: warehouse_id,
                user_id: @user_id,
                date: swiver_deliverynote.date,
                transactorable_type: 'User',
                transactorable_id: @user_id,
                transactionable_type: 'DeliveryNote',
                transactionable_id: leanios_deliverynote.id,
                delivery_note_id: leanios_deliverynote.id,
                foreign_id: swiver_deliverynote.id
              }

              transaction = ::Transaction.create!(transaction_params)
              Rails.logger.info "Transaction created for product #{product.name}, quantity #{quantity}"
              transactions << transaction if transaction.is_a?(::Transaction)
            rescue ActiveRecord::RecordInvalid => e
              Rails.logger.error "Failed to create transaction for product #{product.name}: #{e.record.errors.full_messages.join(', ')}"
            rescue StandardError => e
              Rails.logger.error "Error while creating transaction in Leanios: #{e.message}"
            end
          end

          transactions.select { |t| t.is_a?(::Transaction) }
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
            updates[:reference]  = internal_ref.presence || swiver_ref if leanios_product.reference.blank?
            updates[:foreign_id] = product_data['id'] if leanios_product.foreign_id.blank?

            if updates.any?
              leanios_product.update(updates)
              Rails.logger.info "Updated Product #{leanios_product.name} with #{updates.inspect}"
            else
              Rails.logger.info "Product already exists in Leanios: #{leanios_product.name}"
            end

            return leanios_product
          end

          product_params = {
            foreign_id: product_data['id'],
            reference: internal_ref.presence || swiver_ref,
            name: product_data['name'],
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
