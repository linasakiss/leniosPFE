module Integrations
  module Odoo
    module Flows
      class SyncCustomer
        def initialize(company)
          @company = company
        end

        def call(client)
          sync_customer_to_leanios(client)
        end

        def sync_customer_to_leanios(client)
          Apartment::Tenant.switch!(@company.subdomain)
          client = Integrations::Odoo::Models::Client.find(client) # if client.is_a?(Integer)
          leanios_customer = Customer.find_or_create_by(reference: client&.id)
          leanios_customer.name = client.name
          leanios_customer.telephone = client.phone
          leanios_customer.email = client.email
          leanios_customer.save if leanios_customer.changed?
          leanios_customer
        end
      end
    end
  end
end
