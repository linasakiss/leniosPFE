module Integrations
  module Swiver
    module Flows
      class SyncOrder < Base
        def send_to_swiver(order)
          return if order.foreign_id.blank?

          swiver_doc = Integrations::Swiver::Document.find(api_key, order.foreign_id)

          if swiver_doc.nil? || (swiver_doc.is_a?(Hash) && swiver_doc['errors'].present?)
            Rails.logger.info "[Swiver SyncOrder] ⚠️ Order #{order.id} has foreign_id #{order.foreign_id} but does not exist in Swiver. Skipping sync."
            return
          end

          update_swiver_document(order)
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

        def build_swiver_payload(order, swiver_doc)
          existing_lines = swiver_doc.document_lines.index_by { |l| l['product'] }

          merged_lines = order.demand_line_items.map do |d|
            leanios_product = d.product

            swiver_product = Integrations::Swiver::Flows::SyncProduct.new(Apartment::Tenant.current).send_to_swiver(leanios_product)

            unless swiver_product && leanios_product.foreign_id.present?
              Rails.logger.error "[Swiver SyncOrder] ❌ Failed to sync product #{leanios_product.name}, skipping line."
              next
            end

            product_id = leanios_product.foreign_id
            existing_line = existing_lines[product_id]

            {
              type: '0',
              product: product_id,
              product_label: leanios_product.name,
              qty: d.quantity,
              qty1: 1,
              qty2: 1,
              unit: existing_line&.dig('unit') || 21,
              vat: 19,
              discount: 0,
              label: existing_line&.dig('label') || ''
            }
          end.compact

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
