module Integrations
  module Swiver
    module Flows
      class SyncOrder < Base
        def send_to_swiver(leanios_order)
          # STEP 1: Check if the order is already synced by reference
          if leanios_order.reference.present?
            existing_document = Integrations::Swiver::Document.find_by(api_key, reference: leanios_order.reference)
            if existing_document
              Rails.logger.info "Order already exists in Swiver with reference: #{leanios_order.reference}"
              return
            end
          end

          # STEP 2: Create a draft with only type: 4
          draft = Integrations::Swiver::Document.create_draft(api_key, { type: '4' })
          unless draft.is_a?(Hash) && draft['id']
            Rails.logger.error 'Failed to create empty draft in Swiver.'
            return
          end

          document_id = draft['id']
          leanios_order.update(foreign_id: document_id)
          Rails.logger.info "Draft created in Swiver with ID: #{document_id}"

          # STEP 3: Update the document with full payload
          payload = build_swiver_payload(leanios_order)
          updated_document = Integrations::Swiver::Document.update(api_key, document_id, payload)

          if updated_document.is_a?(Hash) && updated_document['errors']
            Rails.logger.error "Failed to update document in Swiver. Errors: #{updated_document['errors']}"
            return
          end

          # STEP 4: Change state to created
          transitioned_document = Integrations::Swiver::Document.change_state(api_key, document_id, { transition: 'to_created' })

          if transitioned_document.is_a?(Hash) && transitioned_document['errors']
            Rails.logger.error "Failed to change document state in Swiver. Errors: #{transitioned_document['errors']}"
            return
          end

          # STEP 5: Save reference after state transition
          reference = transitioned_document['reference']
          leanios_order.update(reference: reference)
          Rails.logger.info "Swiver document finalized. Reference saved to Leanios order: #{reference}"
        end

        private

        def build_swiver_payload(leanios_order)
          leanios_customer = leanios_order.customer
          swiver_customer = if leanios_customer&.foreign_id.present?
                              Integrations::Swiver::Customer.find(swiver_integration.api_key, leanios_customer.foreign_id)
                            end

          {
            type: '4',
            state: 'draft',
            date: leanios_order.duedate&.strftime('%Y-%m-%d') || Time.zone.today.to_s,
            total_amount: leanios_order.demand_line_items.sum(&:total_sell_price).round(3),
            currency: @company.settings['default_currency'] || 'TND',
            contact: swiver_customer&.id || 'Unknown Customer',
            document_lines: leanios_order.demand_line_items.map do |demand_line|
              product = demand_line.product
              next unless product&.foreign_id

              swiver_product = Integrations::Swiver::Product.find(swiver_integration.api_key, product.foreign_id)
              next if swiver_product.blank?

              {
                product: swiver_product.id,
                product_label: swiver_product.name,
                qty: demand_line.quantity,
                unit_price: demand_line.data['unit_sell_price'],
                total: demand_line.total_sell_price,
                vat: 19.0
              }
            end.compact,
            integrationData: [
              {
                id: leanios_order.id,
                sku: leanios_order.uuid,
                idIntegration: swiver_integration.integration_id,
                url: Rails.application.routes.url_helpers.order_path(leanios_order),
                dateSync: Time.zone.now.strftime('%d/%m/%Y %H:%M')
              }
            ]
          }
        end
      end
    end
  end
end
