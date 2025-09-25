module Integrations
  module Swiver
    module Flows
      class SyncOrder < Base
        def send_to_swiver(order)
          if order.foreign_id.present?
            update_swiver_document(order)
          else
            create_swiver_document(order)
          end
        end

        private

        def update_swiver_document(order)
          document_id = order.foreign_id
          swiver_doc = Integrations::Swiver::Document.find(api_key, document_id)
          payload = build_swiver_payload(order, swiver_doc)

          Rails.logger.info "[Swiver] Updating document #{document_id} with payload: #{payload.to_json}"

          updated_document = Integrations::Swiver::Document.update(api_key, document_id, payload)

          if updated_document.is_a?(Hash) && updated_document['errors'].present?
            Rails.logger.error "[Swiver] ❌ Failed to update document #{document_id}: #{updated_document['errors']}"
            return
          end

          Rails.logger.info "[Swiver] ✅ Document #{document_id} updated successfully"
        end

        def create_swiver_document(order)
          if order.reference.present?
            existing_document = Integrations::Swiver::Document.find_by(api_key, reference: order.reference)
            if existing_document
              Rails.logger.info "[Swiver SyncOrder] Order already exists in Swiver with reference: #{order.reference}"
              return
            end
          end

          draft = Integrations::Swiver::Document.create_draft(api_key, { type: '4' })
          unless draft.is_a?(Hash) && draft['id']
            Rails.logger.error '[Swiver SyncOrder] ❌ Failed to create draft in Swiver.'
            return
          end

          document_id = draft['id']
          order.update(foreign_id: document_id)
          Rails.logger.info "[Swiver SyncOrder] Draft created with ID: #{document_id}"

          swiver_doc = Integrations::Swiver::Document.find(api_key, document_id)
          payload = build_swiver_payload(order, swiver_doc)

          updated_document = Integrations::Swiver::Document.update(api_key, document_id, payload)
          if updated_document.is_a?(Hash) && updated_document['errors'].present?
            Rails.logger.error "[Swiver SyncOrder] ❌ Failed to update draft #{document_id}: #{updated_document['errors']}"
            return
          end

          transitioned_document = Integrations::Swiver::Document.change_state(api_key, document_id, { transition: 'to_created' })
          if transitioned_document.is_a?(Hash) && transitioned_document['errors'].present?
            Rails.logger.error "[Swiver SyncOrder] ❌ Failed to change state for #{document_id}: #{transitioned_document['errors']}"
            return
          end

          reference = transitioned_document['reference']
          order.update(reference: reference)
          Rails.logger.info "[Swiver SyncOrder] ✅ Document finalized. Reference saved: #{reference}"
        end

        def build_swiver_payload(order, swiver_doc)
          existing_lines = swiver_doc.document_lines.index_by { |l| l['product'] }

          merged_lines = order.demand_line_items.map do |d|
            product_id = d.product.foreign_id
            existing_line = existing_lines[product_id]

            {
              type: '0',
              product: product_id,
              product_label: d.product.name,
              qty: d.quantity,
              qty1: 1,
              qty2: 1,
              unit: existing_line&.dig('unit') || 21,
              vat: 19,
              discount: 0,
              label: existing_line&.dig('label') || ''
            }
          end

          {
            type: '4',
            date: order.duedate&.strftime('%Y-%m-%d') || Time.zone.today.to_s,
            total_amount: order.demand_line_items.sum(&:total_sell_price).round(3),
            currency: @company.settings['default_currency'] || 'TND',
            contact: order.customer&.foreign_id || 16,
            document_lines: merged_lines
          }
        end
      end
    end
  end
end
