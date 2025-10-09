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

            new_batch = ::Batch.create!(
              quantity: quantity,
              product_id: product.id,
              number: ::Batch.number_from_id,
              supplier_id: leanios_supplier.id,
              foreign_id: swiver_supplierdeliverynote.reference
            )
            Rails.logger.info "Batch created in Leanios: #{new_batch.name} for product #{product.name}"

            transaction = ::Transaction.create!(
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
            )
            Rails.logger.info "Transaction created for batch #{new_batch.name} and product #{product.name}"

            transactions << transaction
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
            leanios_supplier.update!(updates) if updates.any?
            Rails.logger.info "Supplier already exists in Leanios: #{leanios_supplier.name}"
            leanios_supplier
          else
            new_supplier = ::Supplier.create!(
              foreign_id: swiver_supplierdeliverynote.contact['id'],
              reference: swiver_supplierdeliverynote.contact['reference'],
              name: swiver_supplierdeliverynote.contact['company_name'],
              email: swiver_supplierdeliverynote.contact['email'],
              telephone: swiver_supplierdeliverynote.contact['phone1'],
              contact_name: swiver_supplierdeliverynote.contact['name']
            )
            Rails.logger.info "Supplier created in Leanios: #{new_supplier.name}"
            new_supplier
          end
        end

        def find_or_create_product(line)
          product_data = line['product']
          return nil unless product_data

          manufacturer_ref = product_data['manufacturer_ref'].presence
          internal_ref     = product_data['internal_ref'].presence
          swiver_ref       = product_data['reference'].presence
          swiver_id        = product_data['id']

          prioritized_reference = manufacturer_ref || internal_ref || swiver_ref

          leanios_product = ::Product.find_by(reference: prioritized_reference) ||
                            ::Product.find_by(foreign_id: swiver_id)

          if leanios_product
            updates = {}
            updates[:reference]  = prioritized_reference if leanios_product.reference.blank? || leanios_product.reference != prioritized_reference
            updates[:foreign_id] = swiver_id if leanios_product.foreign_id.blank? || leanios_product.foreign_id != swiver_id
            leanios_product.update!(updates) if updates.any?
            Rails.logger.info "Product already exists in Leanios: #{leanios_product.name}"
            leanios_product
          else
            new_product = ::Product.create!(
              foreign_id: swiver_id,
              reference: prioritized_reference,
              name: product_data['name'],
              unit: product_data.dig('unit', 'code'),
              is_component: true
            )
            Rails.logger.info "Product created in Leanios: #{new_product.name}"
            new_product
          end
        end

        private

        def find_existing_product(product_data)
          return nil unless product_data

          ::Product.find_by(reference: product_data['manufacturer_ref'].presence || product_data['internal_ref'].presence || product_data['reference']) ||
            ::Product.find_by(foreign_id: product_data['id'])
        end
      end
    end
  end
end
