module Integrations
  module Swiver
    module Flows
      class SyncSupplier < Base
        def send_supplier_to_swiver(leanios_supplier)
          existing_supplier = nil

          if leanios_supplier.reference.present?
            existing_supplier = Integrations::Swiver::Supplier.find_by(api_key, reference: leanios_supplier.reference) rescue nil
          end

          if !existing_supplier && leanios_supplier.foreign_id.present?
            existing_supplier = Integrations::Swiver::Supplier.find(api_key, leanios_supplier.foreign_id) rescue nil
          end

          if existing_supplier
            if leanios_supplier.foreign_id.blank?
              leanios_supplier.update_columns(foreign_id: existing_supplier.id)
            elsif leanios_supplier.reference.blank?
              leanios_supplier.update_columns(reference: existing_supplier.reference)
            end

            Rails.logger.info "Supplier already exists in Swiver: #{existing_supplier.reference}"
          else
            swiver_payload = build_swiver_payload(leanios_supplier)
            supplier = Integrations::Swiver::Supplier.create(api_key, swiver_payload)

            Rails.logger.info "Raw Swiver response: #{supplier.inspect}"

            if supplier.is_a?(Hash) && supplier['errors']
              Rails.logger.error "Failed to sync supplier with Swiver. Errors: #{supplier['errors']}"
            elsif supplier.respond_to?(:id) && supplier.respond_to?(:reference)
              leanios_supplier.update_columns(reference: supplier.reference, foreign_id: supplier.id)
              Rails.logger.info "Supplier synced successfully with Swiver: #{supplier.reference}"
            else
              Rails.logger.error "Unexpected response from Swiver: #{supplier.inspect}"
            end
          end
        end

        def update_supplier_in_swiver(leanios_supplier)
          return if leanios_supplier.foreign_id.blank?

          swiver_payload = build_swiver_payload(leanios_supplier)
          result = Integrations::Swiver::Supplier.update(api_key, leanios_supplier.foreign_id, swiver_payload)

          if result.is_a?(Hash) && result['errors']
            Rails.logger.error "Failed to update supplier in Swiver. Errors: #{result['errors']}"
          else
            Rails.logger.info "Supplier updated successfully in Swiver: #{leanios_supplier.reference}"
          end
        rescue StandardError => e
          Rails.logger.error "Exception while updating supplier in Swiver: #{e.message}"
        end

        def sync_all_suppliers_to_swiver
          ::Supplier.where(foreign_id: nil).find_each do |leanios_supplier|
            send_supplier_to_swiver(leanios_supplier)
          end
          true
        end

        private

        def build_swiver_payload(leanios_supplier)
          {
            name: leanios_supplier.contact_name.presence || leanios_supplier.name,
            email: leanios_supplier.email.presence || '',
            phone1: leanios_supplier.telephone.presence || '',
            phone2: nil,
            phone3: nil,
            type: 1,
            fax: nil,
            registration: nil,
            company_name: leanios_supplier.name,
            turnover: '0',
            debt: nil,
            enabled: true,
            contact_phones: if leanios_supplier.telephone.present?
                              [
                                {
                                  type: 1,
                                  country: 'TN',
                                  value: leanios_supplier.telephone,
                                  is_default: true,
                                  display_in_doc: true
                                }
                              ]
                            else
                              []
                            end,
            contact_address: [],
            integration_data: [
              {
                id: leanios_supplier.id,
                sku: leanios_supplier.uuid || "SKU-#{leanios_supplier.id}",
                url: Rails.application.routes.url_helpers.supplier_path(leanios_supplier),
                idIntegration: swiver_integration&.integration_id,
                dateSync: Time.zone.now.strftime('%d/%m/%Y %H:%M')
              }
            ]
          }
        end
      end
    end
  end
end
