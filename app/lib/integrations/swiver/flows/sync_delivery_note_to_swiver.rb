module Integrations
  module Swiver
    module Flows
      class SyncDeliveryNoteToSwiver < Base
        def sync_deliverynote_to_swiver(delivery_note_id)
          leanios_delivery_note = DeliveryNote.find_by(id: delivery_note_id)
          return unless leanios_delivery_note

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

          draft_document = Integrations::Swiver::Document.create_draft(api_key, { type: '5' })
          return unless draft_document.is_a?(Hash) && draft_document['id']

          payload = build_payload_for_delivery_note(leanios_delivery_note, out_transactions)
          return if payload[:document_lines].blank?

          Integrations::Swiver::Document.update(api_key, draft_document['id'], payload)

          transitioned_document = Integrations::Swiver::Document.change_state(api_key, draft_document['id'], { transition: 'to_created' })

          if transitioned_document&.reference.present?
            out_transactions.each { |transaction| transaction.update_columns(foreign_id: draft_document['id']) }
            leanios_delivery_note.update(
              foreign_id: draft_document['id'],
              reference: transitioned_document&.reference
            )
            Rails.logger.info "DeliveryNote sync successful: #{transitioned_document&.reference}"
          else
            Rails.logger.error "DeliveryNote sync failed for id #{delivery_note_id}"
          end
        end

        private

        def build_payload_for_delivery_note(leanios_delivery_note, out_transactions)
          leanios_customer = ::Customer.find_by(id: swiver_integration.leanios_customer)

          if leanios_customer.nil?
            swiver_integration.create_and_sync_customer_and_supplier
            leanios_customer = ::Customer.find_by(id: swiver_integration.reload.leanios_customer)
            return {} if leanios_customer.nil?
          end

          contact = Integrations::Swiver::Customer.find(api_key, leanios_customer.foreign_id.to_i)
          return {} if contact.nil?

          document_lines = out_transactions.map do |transaction|
            product = transaction.product
            next unless product&.foreign_id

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
              taxes: [],
              inventory: 1,
              product_inventory_extras: []
            }
          end.compact

          {
            type: 5,
            date: leanios_delivery_note.created_at.strftime('%Y-%m-%d'),
            currency: @company.settings['default_currency'] || 'TND',
            contact: contact.id,
            warehouse: swiver_integration.default_warehouse_id.to_s,
            document_lines: document_lines,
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
      end
    end
  end
end
