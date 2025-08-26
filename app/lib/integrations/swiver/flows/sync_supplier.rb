module Integrations
  module Swiver
    module Flows
      class SyncSupplier < Base
        def send_supplier_to_swiver(leanios_supplier)
          if leanios_supplier.foreign_id
            supplier = Integrations::Swiver::Supplier.find(api_key, leanios_supplier.foreign_id)
            Rails.logger.info "Supplier already exists in Swiver: #{supplier.reference}"
          else
            swiver_payload = build_swiver_payload(leanios_supplier)

            supplier = Integrations::Swiver::Supplier.create(api_key, swiver_payload)

            Rails.logger.info "Raw Swiver response: #{supplier.inspect}"

            if supplier.is_a?(Hash) && supplier['errors']
              Rails.logger.error "Failed to sync supplier with Swiver. Errors: #{supplier['errors']}"
            elsif supplier.respond_to?(:id) && supplier.respond_to?(:reference)
              leanios_supplier.update(reference: supplier.reference, foreign_id: supplier.id)
              Rails.logger.info "Supplier synced successfully with Swiver: #{supplier.reference}"
            else
              Rails.logger.error "Unexpected response from Swiver: #{supplier.inspect}"
            end
          end
        end

        def sync_all_suppliers_to_swiver
          ::Supplier.where(foreign_id: nil).find_each do |leanios_supplier|
            send_supplier_to_swiver(leanios_supplier)
          end
        end

        private

        def build_swiver_payload(leanios_supplier)
          {
            name: leanios_supplier.name,
            email: leanios_supplier.email,
            phone1: leanios_supplier.telephone,
            phone2: nil,
            phone3: nil,
            type: 1,
            fax: nil,
            registration: nil,
            company_name: leanios_supplier.contact_name,
            turnover: '0',
            debt: nil,
            enabled: true,
            contact_phones: [
              {
                type: 1,
                country: 'TN',
                value: leanios_supplier.telephone,
                is_default: true,
                display_in_doc: true
              }
            ],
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
