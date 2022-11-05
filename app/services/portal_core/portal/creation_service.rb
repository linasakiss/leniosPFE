module PortalCore
  module Portal
    class CreationService < ApplicationService
      def initialize(current_company, portal_params)
        super()
        @current_company = current_company
        @customer = Customer.find_by(uuid: portal_params[:supplier_customer_id])
        @company_type = CompanyType.find_by(name: 'customer')
        @portal_params = portal_params
      end

      def call
        ActiveRecord::Base.transaction do
          unless @customer.nil?
            @customer_company = create_company
            @portal = @current_company.portals.create(portal_params)
          end
        end
        @portal
      end

      private

      def portal_params
        @portal_params.merge(customer_id: @customer_company.id)
      end

      def create_company
        company = Company.find_by(uuid: @customer.uuid)
        if company.nil?
          Company.create(name: @customer&.name, subdomain: Generator::Subdomain.random, company_type_id: @company_type.id, uuid: @customer.uuid)
        else
          company
        end
      end
    end
  end
end
