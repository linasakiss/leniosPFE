module Integrations
  module Swiver
    module Flows
      class SyncDeliverynoteToLeanios < Base
        def sync_deliverynote_from_swiver(swiver_deliverynote_id)
          Apartment::Tenant.switch!(@company.subdomain)
          leanios_deliverynote = ::DeliveryNote.find_by(foreign_id: swiver_deliverynote_id)
          leanios_production = ::Production.find_by(reference: swiver_deliverynote_id)
          if leanios_deliverynote
            Rails.logger.info "DeliveryNote already exists in Leanios: #{leanios_deliverynote.foreign_id}"
            leanios_deliverynote
          elsif leanios_production
            Rails.logger.info "Production already exists in Leanios: #{leanios_production.reference}"
            leanios_production
          else
            swiver_deliverynote = Integrations::Swiver::Document.find(api_key, swiver_deliverynote_id)
            Rails.logger.info "Swiver deliverynote: #{swiver_deliverynote}"
            sync_deliverynote(swiver_deliverynote)

          end
        end

        def sync_deliverynote(swiver_deliverynote)
          warehouse_id = swiver_integration&.connection_warehouse&.[]('finished_product_warehouse_id')
          leanios_deliverynote = ::DeliveryNote.create!(
            note: swiver_deliverynote.reference,
            foreign_id: swiver_deliverynote.id,
            duedate: swiver_deliverynote.date,
            warehouse_id: warehouse_id,
            company_id: @company.id,
            number: ::DeliveryNote.find_number
          )

          transactions = []

          swiver_deliverynote.document_lines.each do |line|
            product = ::Product.find_by(foreign_id: line.dig('product', 'id'))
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
