module Integrations
  module Swiver
    module Flows
      class SyncDeliverynoteToLeanios < Base
        def sync_deliverynote_from_swiver(swiver_deliverynote_id)
          Apartment::Tenant.switch!(@company.subdomain)
          swiver_deliverynote = Integrations::Swiver::Document.find(api_key, swiver_deliverynote_id)

          if swiver_deliverynote.integration_data.present?
            data_urls = swiver_deliverynote.integration_data.map { |d| d['url'].to_s }

            if data_urls.any? { |url| url.include?('/warehouses/') }
              Rails.logger.info "DeliveryNote #{swiver_deliverynote_id} originated from Leanios (warehouse), skipping sync."
              return
            end

            if data_urls.any? { |url| url.include?('/productions/') }
              Rails.logger.info "DeliveryNote #{swiver_deliverynote_id} originated from Leanios (production), skipping sync."
              return
            end
          end

          existing_tx = ::Transaction.find_by(foreign_id: swiver_deliverynote.id)

          if existing_tx.present?
            if existing_tx.transactionable_type.nil?
              Rails.logger.info "Transaction #{existing_tx.id} exists with foreign_id #{swiver_deliverynote.id} and no transactionable_type → created by SyncTransactionToSwiver. Skipping sync."
              return
            end

            if existing_tx.transactionable_type == 'Production'
              Rails.logger.info "Transaction #{existing_tx.id} belongs to a Production → created by SyncProductionToSwiver. Skipping sync."
              return
            end
          end

          leanios_deliverynote = ::DeliveryNote.find_by(reference: swiver_deliverynote.reference) ||
                                 ::DeliveryNote.find_by(foreign_id: swiver_deliverynote.id)

          if leanios_deliverynote
            update_deliverynote(leanios_deliverynote, swiver_deliverynote)
            return leanios_deliverynote
          end

          leanios_production = ::Production.find_by(reference: swiver_deliverynote_id)

          if leanios_production
            Rails.logger.info "DeliveryNote #{swiver_deliverynote_id} is related to existing Production #{leanios_production.reference}. Skipping creation."
            return leanios_production
          end

          Rails.logger.info "Syncing new Swiver DeliveryNote #{swiver_deliverynote_id} → Leanios"
          sync_deliverynote(swiver_deliverynote)
        end

        def update_deliverynote(leanios_deliverynote, swiver_deliverynote)
          leanios_deliverynote.update(
            duedate: swiver_deliverynote.date,
            foreign_id: swiver_deliverynote.id,
            reference: swiver_deliverynote.reference,
            note: swiver_deliverynote.notes&.presence || swiver_deliverynote.reference
          )

          warehouse = warehouse_from_swiver_document(swiver_deliverynote)
          warehouse_id = warehouse&.id || swiver_integration&.connection_warehouse&.[]('finished_product_warehouse_id')

          swiver_lines = swiver_deliverynote.document_lines

          swiver_product_keys = []

          swiver_lines.each do |line|
            product = sync_product(line, swiver_deliverynote.currency)
            next unless product

            quantity  = line['qty'].to_f
            sw_key    = "#{swiver_deliverynote.id}-#{product.id}"
            swiver_product_keys << sw_key

            existing_transaction =
              leanios_deliverynote.transactions.find do |t|
                t.product_id == product.id && t.foreign_id == swiver_deliverynote.id
              end

            if existing_transaction
              updates = {}
              updates[:quantity] = quantity if existing_transaction.quantity != quantity
              updates[:date]     = swiver_deliverynote.date if existing_transaction.date != swiver_deliverynote.date
              existing_transaction.update!(updates) if updates.any?
              next
            end

            ::Transaction.create!(
              transaction_type: :out,
              product_id: product.id,
              quantity: quantity,
              warehouse_id: warehouse_id,
              user_id: @user_id,
              date: swiver_deliverynote.date,
              transactionable_type: 'DeliveryNote',
              transactionable_id: leanios_deliverynote.id,
              delivery_note_id: leanios_deliverynote.id,
              foreign_id: swiver_deliverynote.id,
              transactorable_type: 'User',
              transactorable_id: @user_id
            )
          end

          leanios_deliverynote.transactions.each do |t|
            key = "#{t.foreign_id}-#{t.product_id}"
            t.destroy unless swiver_product_keys.include?(key)
          end

          leanios_deliverynote
        end

        def sync_deliverynote(swiver_deliverynote)
          warehouse = warehouse_from_swiver_document(swiver_deliverynote)
          warehouse_id = warehouse&.id || swiver_integration&.connection_warehouse&.[]('finished_product_warehouse_id')

          leanios_deliverynote = ::DeliveryNote.create!(
            note: swiver_deliverynote.notes&.presence || swiver_deliverynote.reference,
            foreign_id: swiver_deliverynote.id,
            duedate: swiver_deliverynote.date,
            warehouse_id: warehouse_id,
            company_id: @company.id,
            number: ::DeliveryNote.find_number,
            reference: swiver_deliverynote.reference
          )

          swiver_deliverynote.document_lines.each do |line|
            product = sync_product(line, swiver_deliverynote.currency)
            next unless product

            ::Transaction.create!(
              transaction_type: :out,
              product_id: product.id,
              quantity: line['qty'].to_f,
              warehouse_id: warehouse_id,
              user_id: @user_id,
              date: swiver_deliverynote.date,
              transactorable_type: 'User',
              transactorable_id: @user_id,
              transactionable_type: 'DeliveryNote',
              transactionable_id: leanios_deliverynote.id,
              delivery_note_id: leanios_deliverynote.id,
              foreign_id: swiver_deliverynote.id
            )
          end

          leanios_deliverynote
        end

        def sync_product(line, currency)
          product_data = line['product']
          return unless product_data

          manufacturer_ref = product_data['manufacturer_ref'].presence
          internal_ref     = product_data['internal_ref'].presence
          swiver_ref       = product_data['reference'].presence
          swiver_id        = product_data['id']
          line_unit_price = line['unit_price'].to_f
          product_unit_price = product_data['unit_price'].to_f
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

            PaperTrail.request(whodunnit: 'swiver integration (sync deliverynote)') do
              leanios_product.update!(updates) if updates.any?
            end

            create_sell_price(leanios_product, line_unit_price, currency) if line_unit_price.positive?

            Rails.logger.info "✅ Product already exists in Leanios: #{leanios_product.name}"
            return leanios_product
          end

          product_params = {
            foreign_id: swiver_id,
            reference: prioritized_reference,
            name: product_data['name'],
            unit: product_data.dig('unit', 'code'),
            is_final_product: true
          }

          product_params[:customer_reference] = internal_ref if manufacturer_ref.present?

          new_product = ::Product.create!(product_params)
          Rails.logger.info "✅ Product created in Leanios: #{new_product.name}"

          if product_data['category'].present?
            category_ref = product_data['category']['id'].to_s

            category = ProductCategory.find_by(reference: category_ref)

            category ||= Integrations::Swiver::Flows::SyncCategoryToLeanios.new(Apartment::Tenant.current).send(:sync_category, product_data['category'])

            if category && !new_product.product_categories.exists?(uuid: category.uuid)
              new_product.product_categories << category
              Rails.logger.info "Category #{category.name} linked to product #{new_product.name}"
            end
          end

          unless float_equal?(line_unit_price, product_unit_price)
            create_sell_price(new_product, product_unit_price, currency)
          end
          create_sell_price(new_product, line_unit_price, currency)

          new_product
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

        def warehouse_from_swiver_document(swiver_deliverynote)
          sw_wh = swiver_deliverynote.warehouse
          return nil if sw_wh.blank?

          swiver_id  = sw_wh['id']
          swiver_ref = sw_wh['reference']

          warehouse = ::Warehouse.find_by(reference: swiver_ref) ||
                      ::Warehouse.find_by(foreign_id: swiver_id)

          return nil if warehouse.blank?

          if warehouse.reference.blank? && warehouse.foreign_id.blank?
            Rails.logger.info "Warehouse #{warehouse.id} has no reference and no foreign_id "
            return nil
          end

          to_update = {}
          to_update[:reference]  = swiver_ref if warehouse.reference.blank? && swiver_ref.present?
          to_update[:foreign_id] = swiver_id  if warehouse.foreign_id.blank? && swiver_id.present?
          warehouse.update(to_update) if to_update.any?

          warehouse
        end

        private

        def float_equal?(num_a, num_b, epsilon = 0.0001)
          return false if num_a.nil? || num_b.nil?

          (num_a.to_f - num_b.to_f).abs < epsilon
        end
      end
    end
  end
end
