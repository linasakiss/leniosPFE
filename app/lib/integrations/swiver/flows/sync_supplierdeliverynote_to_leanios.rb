module Integrations
  module Swiver
    module Flows
      class SyncSupplierdeliverynoteToLeanios < Base
        def sync_supplierdeliverynote_from_swiver(swiver_deliverynote_id)
          Apartment::Tenant.switch!(@company.subdomain)
          leanios_production = ::Production.find_by(foreign_id: swiver_deliverynote_id)
          swiver_supplierdeliverynote = Integrations::Swiver::Document.find(api_key, swiver_deliverynote_id)

          all_synced = swiver_supplierdeliverynote.document_lines.all? do |line|
            product = find_existing_product(line['product'])
            product && ::Transaction.exists?(foreign_id: swiver_deliverynote_id, product: product)
          end

          if all_synced
            updated_transactions = sync_transaction(swiver_supplierdeliverynote, update_only: true)
            return updated_transactions.first if updated_transactions.present?
          elsif leanios_production
            Rails.logger.info "Production already exists in Leanios: #{leanios_production.foreign_id}"
            return leanios_production
          else
            transactions = sync_transaction(swiver_supplierdeliverynote)
            return transactions.first if transactions.present?
          end

          nil
        end

        def sync_transaction(swiver_supplierdeliverynote, update_only: false)
          leanios_supplier = find_or_create_supplier(swiver_supplierdeliverynote)
          return unless leanios_supplier

          @current_supplier = leanios_supplier
          warehouse = find_or_update_warehouse(swiver_supplierdeliverynote.warehouse)
          warehouse_id = warehouse&.id || swiver_integration&.connection_warehouse&.[]('row_material_warehouse_id')
          transactions = []
          swiver_product_ids = []

          swiver_supplierdeliverynote.document_lines.each do |line|
            product = find_or_create_product(line, swiver_supplierdeliverynote.currency)
            next unless product

            swiver_product_ids << product.id
            quantity = line['qty'].to_f

            existing_transaction = ::Transaction.find_by(foreign_id: swiver_supplierdeliverynote.id, product: product)

            if existing_transaction
              updates = {}
              updates[:quantity] = quantity if existing_transaction.quantity != quantity
              updates[:date]     = swiver_supplierdeliverynote.date if existing_transaction.date != swiver_supplierdeliverynote.date
              existing_transaction.update!(updates) if updates.any?
              transactions << existing_transaction
              next
            end

            next if update_only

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

          if update_only
            ::Transaction.where(foreign_id: swiver_supplierdeliverynote.id).where.not(product_id: swiver_product_ids).destroy_all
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

        def find_or_create_product(line, currency)
          product_data = line['product']
          return nil unless product_data

          manufacturer_ref = product_data['manufacturer_ref'].presence
          internal_ref     = product_data['internal_ref'].presence
          swiver_ref       = product_data['reference'].presence
          swiver_id        = product_data['id']
          line_unit_price  = line['unit_price'].to_f
          prioritized_reference = manufacturer_ref || internal_ref || swiver_ref

          leanios_product = ::Product.find_by(reference: prioritized_reference) ||
                            ::Product.find_by(foreign_id: swiver_id)

          if leanios_product
            updates = {}
            updates[:reference]  = prioritized_reference if leanios_product.reference.blank? || leanios_product.reference != prioritized_reference
            updates[:foreign_id] = swiver_id if leanios_product.foreign_id.blank? || leanios_product.foreign_id != swiver_id
            if manufacturer_ref.present? && internal_ref.present? && (leanios_product.customer_reference.blank? || leanios_product.customer_reference != internal_ref)
              updates[:customer_reference] = internal_ref
            end
            PaperTrail.request(whodunnit: 'swiver integration (sync supplier_deliverynote)') do
              leanios_product.update!(updates) if updates.any?
            end
            Rails.logger.info "Product already exists in Leanios: #{leanios_product.name}"
          else
            leanios_product = ::Product.create!(
              foreign_id: swiver_id,
              reference: prioritized_reference,
              name: product_data['name'],
              unit: product_data.dig('unit', 'code'),
              is_component: true
            )
            leanios_product.update(customer_reference: internal_ref) if manufacturer_ref.present? && internal_ref.present?
            Rails.logger.info "Product created in Leanios: #{leanios_product.name}"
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

          create_buy_price(leanios_product, line_unit_price, currency) if line_unit_price.positive?

          leanios_product
        end

        def create_buy_price(product, unit_price, currency)
          unit_price = unit_price.to_f
          return if unit_price.zero?

          latest_price = product.prices.where(price_type: '0', supplier_id: @current_supplier.id).order(created_at: :desc).first

          if latest_price && float_equal?(latest_price.amount, unit_price)
            return latest_price
          end

          new_price = ::Price.create!(
            product: product,
            amount: unit_price,
            price_type: '0',
            supplier_id: @current_supplier.id,
            currency: currency || Company.find_by(subdomain: Apartment::Tenant.current)&.settings&.dig('default_currency') || 'TND'
          )

          Rails.logger.info "Buy price created for product #{product.name}: #{unit_price} #{currency}"
          new_price
        end

        def find_or_update_warehouse(swiver_warehouse)
          return nil if swiver_warehouse.blank?

          swiver_id  = swiver_warehouse['id']
          swiver_ref = swiver_warehouse['reference']

          warehouse = ::Warehouse.find_by(reference: swiver_ref) ||
                      ::Warehouse.find_by(foreign_id: swiver_id)

          return nil if warehouse.blank?

          if warehouse.reference.blank? && warehouse.foreign_id.blank?
            Rails.logger.info "Warehouse #{warehouse.id} has no reference and no foreign_id "
            return nil
          end

          updates = {}
          updates[:reference]  = swiver_ref if warehouse.reference.blank? && swiver_ref.present?
          updates[:foreign_id] = swiver_id  if warehouse.foreign_id.blank? && swiver_id.present?
          warehouse.update!(updates) if updates.any?

          warehouse
        end

        private

        def find_existing_product(product_data)
          return nil unless product_data

          ::Product.find_by(reference: product_data['manufacturer_ref'].presence || product_data['internal_ref'].presence || product_data['reference']) ||
            ::Product.find_by(foreign_id: product_data['id'])
        end

        def float_equal?(num_a, num_b, epsilon = 0.0001)
          return false if num_a.nil? || num_b.nil?

          (num_a.to_f - num_b.to_f).abs < epsilon
        end
      end
    end
  end
end
