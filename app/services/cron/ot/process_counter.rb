module Cron
  module Ot
    class ProcessCounter
      def initialize
        @companies = Company.where(connected_factory: true)
      end

      def call
        @companies.each do |company|
          Apartment::Tenant.switch(company.subdomain) do
            Machine.undeleted_machine.where(connected: true).each do |machine|
              ::OT::ProcessOtCounter.new(company.subdomain, machine.id).call
            end
          end
        end
      end
    end
  end
end
