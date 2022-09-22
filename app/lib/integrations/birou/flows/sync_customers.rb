module Integrations
  module Birou
    module Flows
      class SyncCustomers
        def initialize(company)
          @company = company
        end

        def call
          sync_missing_customers_to_leanios
          sync_missing_customers_to_birou
        end

        def sync_missing_customers_to_leanios
          Apartment::Tenant.switch! @company.subdomain
          missing_birou_customers_in_leanios.each do |birou_customer|
            Customer.find_or_create_by(reference: birou_customer['hashed_id']) do |leanios_customer|
              leanios_customer.name = birou_customer['display_name']
              leanios_customer.contact_name = birou_customer['first_name'].to_s + birou_customer['last_name'].to_s
              leanios_customer.telephone = birou_customer['phone']
              leanios_customer.email = birou_customer['email']
            end
          end
        end

        def sync_missing_customers_to_birou
          Apartment::Tenant.switch! @company.subdomain
          missing_leanios_customers_in_birou.each do |leanios_customer|
            response = client.create_client(
              {
                organisation: leanios_customer.name,
                first_name: leanios_customer.name.split(' ')&.first,
                last_name: leanios_customer.name.split(' ')&.last,
                phone: leanios_customer.telephone,
                email: leanios_customer.email,
                display_name: 1,
                title: 1,
                currency_id: 'rorJ', # hashed ID for TND
                activity_id: 'xJJ' # hashed ID for industrie
              }
            )
            leanios_customer.update(reference: response.dig('data', 'client', 'hashed_id'))
          end
        end

        private

        def client
          raise 'No Integration configured for Birou in this company account' unless birou_integration

          @client ||= Integrations::Birou::Client.new(birou_integration.token, birou_integration.birou_company_hashed_id)
        end

        def birou_integration
          @birou_integration ||= ::Birou.first
        end

        def leanios_customers
          @leanios_customers ||= Customer.all
        end

        def birou_customers
          @birou_customers ||= client.clients
        end

        def missing_birou_customers_in_leanios
          diff = birou_customers.pluck('hashed_id') - leanios_customers.pluck(:reference)
          birou_customers.select { |customer| customer['hashed_id'].in?(diff) }
        end

        def missing_leanios_customers_in_birou
          diff = leanios_customers.pluck(:reference) - birou_customers.pluck('hashed_id')
          leanios_customers.where(reference: diff)
        end
      end
    end
  end
end
