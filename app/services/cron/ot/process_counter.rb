module Cron
  module Ot
    class ProcessCounter
      def initialize
        @companies = Company.where(connected_factory: true)
      end

      def call
        @companies.each do |company|
          Apartment::Tenant.switch(company.subdomain) do
            Machine.where(ot_counter_active: true).each do |machine|
              ::OT::ProcessOtCounter.new(company.subdomain, machine.id).call
            end
          end
        end
      end
    end
  end
end
