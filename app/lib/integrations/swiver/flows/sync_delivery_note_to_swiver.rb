module Integrations
  module Swiver
    module Flows
      class SyncDeliveryNoteToSwiver < Base
        def sync_deliverynote_to_swiver(delivery_note_id)
          leanios_delivery_note = DeliveryNote.find_by(id: delivery_note_id)
          return unless leanios_delivery_note

          if leanios_delivery_note.foreign_id.present?
            swiver_doc = Integrations::Swiver::Document.find(api_key, leanios_delivery_note.foreign_id)
            if swiver_doc&.integration_data.nil? || swiver_doc.integration_data.empty?
              Rails.logger.info "⛔ Skipping sync: DeliveryNote #{leanios_delivery_note.id} was created in Swiver"
              return
            end
          end

          return if leanios_delivery_note.transactions.empty?

          out_transactions = ::Transaction.where(
            transactionable_id: leanios_delivery_note.id,
            transactionable_type: 'DeliveryNote',
            transaction_type: 'out'
          )
          return if out_transactions.blank?

          synced_products = []

          ::Product.where(id: out_transactions.pluck(:product_id).uniq.compact).find_each do |product|
            synced_product = Integrations::Swiver::Flows::SyncProduct.new(Apartment::Tenant.current).send_to_swiver(product)
            synced_products << synced_product if synced_product&.id
          end
          return if synced_products.empty?

          if leanios_delivery_note.foreign_id.present?
            update_deliverynote_in_swiver(leanios_delivery_note, out_transactions)
            return
          end

          draft_document = Integrations::Swiver::Document.create_draft(api_key, { type: '5' })
          return unless draft_document.is_a?(Hash) && draft_document['id']

          payload = build_payload_for_delivery_note(leanios_delivery_note, out_transactions)
          return if payload[:document_lines].blank?

          Integrations::Swiver::Document.update(api_key, draft_document['id'], payload)

          leanios_delivery_note.update_column(:foreign_id, draft_document['id'])
          out_transactions.update_all(foreign_id: draft_document['id'])

          Rails.logger.info "DeliveryNote draft created in Swiver: foreign_id #{draft_document['id']}"
        end

        def update_deliverynote_reference(swiver_document_id)
          leanios_delivery_note = DeliveryNote.find_by(foreign_id: swiver_document_id)
          return unless leanios_delivery_note
          return if leanios_delivery_note.reference.present?

          transitioned_document = Integrations::Swiver::Document.find(api_key, swiver_document_id)
          if transitioned_document&.reference.present?
            leanios_delivery_note.update_column(:reference, transitioned_document.reference)
            Rails.logger.info "DeliveryNote reference updated: #{transitioned_document.reference}"
          else
            Rails.logger.error "No reference found in Swiver for DeliveryNote foreign_id #{swiver_document_id}"
          end
        end

        def update_deliverynote_in_swiver(leanios_delivery_note, out_transactions)
          swiver_id = leanios_delivery_note.foreign_id
          existing_doc = Integrations::Swiver::Document.find(api_key, swiver_id)
          return if existing_doc.nil?

          Rails.logger.info "🟢 Updating Swiver DeliveryNote #{swiver_id}"

          payload = build_payload_for_delivery_note(leanios_delivery_note, out_transactions)
          return if payload[:document_lines].blank?

          full_payload = {
            id: swiver_id,
            type: existing_doc.type,
            date: format_date(leanios_delivery_note.duedate),
            currency: resolve_currency_from_order(leanios_delivery_note),
            contact: existing_doc.contact['id'],
            warehouse: (leanios_delivery_note.warehouse&.foreign_id.presence || swiver_integration.default_warehouse_id.to_s),
            document_lines: payload[:document_lines],
            document_links: build_document_links(leanios_delivery_note),
            notes: generate_notes_html(out_transactions),
            integrationData: payload[:integrationData]
          }

          result = Integrations::Swiver::Document.update(api_key, swiver_id, full_payload)
          out_transactions.update_all(foreign_id: swiver_id)
          Rails.logger.info "🔄 Swiver update result for #{swiver_id}: #{result.inspect}"
        end

        private

        def resolve_currency_from_order(delivery_note)
          dli_currency = delivery_note&.order&.demand_line_items&.last&.price&.currency
          return dli_currency if dli_currency.present?

          company_currency = @company.settings['default_currency']
          return company_currency if company_currency.present?

          'TND'
        end

        def build_payload_for_delivery_note(leanios_delivery_note, out_transactions)
          leanios_customer = leanios_delivery_note.customer

          if leanios_customer.nil?
            leanios_customer = ::Customer.find_by(id: swiver_integration.leanios_customer)
            if leanios_customer.nil?
              swiver_integration.create_and_sync_customer_and_supplier
              leanios_customer = ::Customer.find_by(id: swiver_integration.reload.leanios_customer)
              return {} if leanios_customer.nil?
            end
          end

          Integrations::Swiver::Flows::SyncCustomer.new(Apartment::Tenant.current).send_to_swiver(leanios_customer)
          contact = Integrations::Swiver::Customer.find(api_key, leanios_customer.foreign_id.to_i)
          return {} if contact.nil?

          document_lines = out_transactions.map do |transaction|
            product = transaction.product
            next unless product&.foreign_id

            leanios_demand_line_item = if leanios_delivery_note.order.present?
                                         leanios_delivery_note.order&.demand_line_items&.find { |dli| dli.product_id == product.id }
                                       end

            unit_price = leanios_demand_line_item&.unit_sell_price || 0
            formatted_unit_price = format('%.3f', unit_price)
            swiver_product = Integrations::Swiver::Product.find(api_key, product.foreign_id.to_i)
            vat_value = swiver_product&.vat&.dig('vat')&.to_i || 0
            vat_value = swiver_integration.connection_warehouse['default_vat'] || 0 if vat_value.zero?

            {
              type: 0,
              id: nil,
              inventory_qty: 0,
              product_description: nil,
              is_description_show: false,
              label: '',
              product_label: product.name,
              product: swiver_product.id,
              weight: 0,
              vat: vat_value,
              discount: 0,
              qty: transaction.quantity,
              qty1: 1,
              qty2: 1,
              unit: swiver_integration.units[product.unit] || swiver_integration.units['pcs'],
              unit_price: formatted_unit_price,
              taxes: [],
              inventory: 1,
              product_inventory_extras: []
            }
          end.compact

          {
            type: 5,
            date: format_date(leanios_delivery_note.duedate),
            currency: resolve_currency_from_order(leanios_delivery_note),
            contact: contact.id,
            warehouse: (leanios_delivery_note.warehouse&.foreign_id.presence || swiver_integration.default_warehouse_id.to_s),
            document_lines: document_lines,
            document_links: build_document_links(leanios_delivery_note),
            notes: generate_notes_html(out_transactions),
            integrationData: [
              {
                id: leanios_delivery_note.id,
                sku: leanios_delivery_note.uuid,
                idIntegration: swiver_integration.integration_id,
                url: Rails.application.routes.url_helpers.delivery_note_path(leanios_delivery_note),
                dateSync: Time.zone.now.strftime('%d/%m/%Y %H:%M')
              }
            ]
          }
        end

        def generate_notes_html(out_transactions)
          return nil if out_transactions.blank?

          html = "<ul style='list-style-type: disc; padding-left: 20px; font-size: 12px;'>"
          out_transactions.each do |transaction|
            product = transaction.product
            next unless product

            batch = transaction.batch
            batch_number = batch&.number || 'N/A'
            expiration = batch&.expiration_date&.strftime('%d/%m/%Y') || 'N/A'

            html += "<li><strong>Product:</strong> #{product.name} | " \
                    "<strong>Batch:</strong> #{batch_number} | " \
                    "<strong>Expiration date:</strong> #{expiration}</li>"
          end
          html += '</ul>'
          html
        end

        def format_date(value)
          return nil if value.blank?

          if value.is_a?(String)
            begin
              parsed = Date.parse(value)
            rescue StandardError
              Rails.logger.error "❌ Impossible to parse date: #{value.inspect}"
              return nil
            end
            parsed.strftime('%Y-%m-%d')
          elsif value.respond_to?(:to_date)
            value.to_date.strftime('%Y-%m-%d')
          else
            Rails.logger.error "❌ Unsupported date format: #{value.inspect}"
            nil
          end
        end

        def build_document_links(leanios_delivery_note)
          return [] if leanios_delivery_note.order&.foreign_id.blank?

          [
            {
              id: leanios_delivery_note.order.foreign_id,
              type: 4
            }
          ]
        end
      end
    end
  end
end
