module Integrations
  module Swiver
    module Flows
      class SyncSupplierdeliverynoteToLeanios < Base
        def sync_supplierdeliverynote_from_swiver(swiver_deliverynote_id)
          Apartment::Tenant.switch!(@company.subdomain)
          leanios_production = ::Production.find_by(foreign_id: swiver_deliverynote_id)
          swiver_supplierdeliverynote = Integrations::Swiver::Document.find(api_key, swiver_deliverynote_id)
          Rails.logger.info "Swiver Supplierdeliverynote: #{swiver_supplierdeliverynote}"

          all_synced = swiver_supplierdeliverynote.document_lines.all? do |line|
            product = find_existing_product(line['product'])
            quantity = line['qty'].to_f
            product && ::Transaction.exists?(
              foreign_id: swiver_deliverynote_id,
              product: product,
              quantity: quantity
            )
          end

          if all_synced
            Rails.logger.info "All transactions already exist in Leanios for delivery note: #{swiver_deliverynote_id}"
            return ::Transaction.where(foreign_id: swiver_deliverynote_id).first
          elsif leanios_production
            Rails.logger.info "Production already exists in Leanios: #{leanios_production.foreign_id}"
            return leanios_production
          else
            transactions = sync_transaction(swiver_supplierdeliverynote)
            return transactions.first if transactions.present?
          end

          nil
        end

        def sync_transaction(swiver_supplierdeliverynote)
          leanios_supplier = find_or_create_supplier(swiver_supplierdeliverynote)
          return unless leanios_supplier

          warehouse_id = swiver_integration&.connection_warehouse&.[]('row_material_warehouse_id')
          transactions = []

          swiver_supplierdeliverynote.document_lines.each do |line|
            product = find_or_create_product(line)
            next unless product

            quantity = line['qty'].to_f

            existing_transaction = ::Transaction.find_by(
              foreign_id: swiver_supplierdeliverynote.id,
              product: product,
              quantity: quantity
            )

            if existing_transaction
              Rails.logger.info "Transaction already exists for product #{product.name}, quantity #{quantity}, delivery note #{swiver_supplierdeliverynote.id}"
              transactions << existing_transaction
              next
            end

            batch_params = {
              quantity: quantity,
              product_id: product.id,
              number: ::Batch.number_from_id,
              supplier_id: leanios_supplier.id,
              foreign_id: swiver_supplierdeliverynote.reference
            }

            begin
              new_batch = ::Batch.create(batch_params)
              if new_batch.persisted?
                Rails.logger.info "Batch created in Leanios: #{new_batch.name} for product #{product.name}"

                transaction_params = {
                  transaction_type: :in,
                  product: product,
                  quantity: quantity,
                  warehouse_id: warehouse_id,
                  user_id: @user_id,
                  date: swiver_supplierdeliverynote.date,
                  transactorable_type: 'User',
                  transactorable_id: @user_id,
                  batch: new_batch,
                  foreign_id: swiver_supplierdeliverynote.id
                }

                transaction = ::Transaction.create(transaction_params)
                if transaction.persisted?
                  Rails.logger.info "Transaction created for batch #{new_batch.name} and product #{product.name}"
                  transactions << transaction
                else
                  Rails.logger.error "Failed to create transaction: #{transaction.errors.full_messages.join(', ')}"
                end
              else
                Rails.logger.error "Failed to create batch in Leanios: #{new_batch.errors.full_messages.join(', ')}"
              end
            rescue StandardError => e
              Rails.logger.error "Error creating batch/transaction: #{e.message}"
            end
          end

          transactions
        end

        def find_or_create_supplier(swiver_supplierdeliverynote)
          leanios_supplier = ::Supplier.find_by(reference: swiver_supplierdeliverynote.contact['reference']) ||
                             ::Supplier.find_by(foreign_id: swiver_supplierdeliverynote.contact['id'])

          if leanios_supplier
            updates = {}
            updates[:reference]  = swiver_supplierdeliverynote.contact['reference'] if leanios_supplier.reference.blank?
            updates[:foreign_id] = swiver_supplierdeliverynote.contact['id'] if leanios_supplier.foreign_id.blank?
            leanios_supplier.update(updates) if updates.any?
            Rails.logger.info "Supplier already exists in Leanios: #{leanios_supplier.name}"
            leanios_supplier
          else
            supplier_params = {
              foreign_id: swiver_supplierdeliverynote.contact['id'],
              reference: swiver_supplierdeliverynote.contact['reference'],
              name: swiver_supplierdeliverynote.contact['company_name'],
              email: swiver_supplierdeliverynote.contact['email'],
              telephone: swiver_supplierdeliverynote.contact['phone1'],
              contact_name: swiver_supplierdeliverynote.contact['name']
            }

            new_supplier = ::Supplier.create(supplier_params)
            if new_supplier.persisted?
              Rails.logger.info "Supplier created in Leanios: #{new_supplier.name}"
              new_supplier
            else
              Rails.logger.error "Failed to create supplier in Leanios: #{new_supplier.errors.full_messages.join(', ')}"
              nil
            end
          end
        end

        def find_or_create_product(line)
          product_data = line['product']
          return nil unless product_data

          internal_ref = product_data['internal_ref']
          swiver_ref   = product_data['reference']
          leanios_product = ::Product.find_by(reference: internal_ref.presence || swiver_ref) ||
                            ::Product.find_by(foreign_id: product_data['id'])

          if leanios_product
            updates = {}
            if leanios_product.reference.blank? && (internal_ref.present? || swiver_ref.present?)
              updates[:reference] = internal_ref.presence || swiver_ref
            end
            updates[:foreign_id] = product_data['id'] if leanios_product.foreign_id.blank?

            if updates.any?
              leanios_product.update(updates)
              Rails.logger.info "Updated Product #{leanios_product.name} with #{updates.inspect}"
            else
              Rails.logger.info "Product already exists in Leanios: #{leanios_product.name}"
            end

            leanios_product
          else
            product_params = {
              foreign_id: product_data['id'],
              reference: internal_ref.presence || swiver_ref,
              name: product_data['name'],
              unit: product_data.dig('unit', 'code'),
              is_component: true
            }

            new_product = ::Product.create(product_params)
            if new_product.persisted?
              Rails.logger.info "Product created in Leanios: #{new_product.name}"
              new_product
            else
              Rails.logger.error "Failed to create product in Leanios: #{new_product.errors.full_messages.join(', ')}"
              nil
            end
          end
        rescue StandardError => e
          Rails.logger.error "Error creating product: #{e.message}"
          nil
        end

        private

        def find_existing_product(product_data)
          return nil unless product_data

          ::Product.find_by(reference: product_data['internal_ref'].presence || product_data['reference']) ||
            ::Product.find_by(foreign_id: product_data['id'])
        end
      end
    end
  end
end
