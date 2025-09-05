module Integrations
  module Swiver
    module Flows
      class SyncCustomer < Base
        def send_to_swiver(leanios_customer)
          existing_customer = nil

          if leanios_customer.reference.present?
            existing_customer = Integrations::Swiver::Customer.find_by(api_key, reference: leanios_customer.reference) rescue nil
          end

          if !existing_customer && leanios_customer.foreign_id.present?
            existing_customer = Integrations::Swiver::Customer.find(api_key, leanios_customer.foreign_id) rescue nil
          end

          if existing_customer
            if leanios_customer.foreign_id.blank?
              leanios_customer.update(foreign_id: existing_customer.id)
            elsif leanios_customer.reference.blank?
              leanios_customer.update(reference: existing_customer.reference)
            end

            Rails.logger.info "Customer already exists in Swiver: #{existing_customer.reference}"
          else
            swiver_payload = build_swiver_payload(leanios_customer)
            customer = Integrations::Swiver::Customer.create(api_key, swiver_payload)

            if customer && !customer.is_a?(Hash)
              leanios_customer.update(reference: customer.reference, foreign_id: customer.id)
              Rails.logger.info "Customer synced successfully with Swiver: #{customer.reference}"
            else
              Rails.logger.error "Failed to sync customer with Swiver. Errors: #{customer&.dig('errors')}"
            end
          end
        end

        private

        def build_swiver_payload(leanios_customer)
          {
            id: leanios_customer.id,
            name: leanios_customer.contact_name,
            phone1: leanios_customer.telephone,
            phone2: nil,
            phone3: nil,
            type: 1,
            email: leanios_customer.email || '',
            contact_address: [],
            fax: nil,
            registration: nil,
            company_name: leanios_customer.name || 'default_company',
            reference: leanios_customer.reference || '',
            enabled: true,
            debt: nil,
            turnover: '0',
            contact_phones: [],
            integration_data: [
              {
                id: leanios_customer.id,
                sku: leanios_customer.uuid || "SKU-#{leanios_customer.id}",
                url: Rails.application.routes.url_helpers.customer_path(leanios_customer),
                idIntegration: swiver_integration.integration_id,
                dateSync: Time.zone.now.strftime('%d/%m/%Y %H:%M')
              }
            ]
          }
        end
      end
    end
  end
end
