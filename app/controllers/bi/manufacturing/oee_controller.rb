module Bi
  module Manufacturing
    class OeeController < BiController
      def index
        @machines = Machine.order(name: :asc).all
        @machine_performances = {}
        @machine_qualities = {}
        @machine_availabilities = {}
        @machine_oees = {}

        @machines.each do |machine|
          oee = Oee::Calculation.new(@current_company, machine, params)
          @machine_performances[machine.name] = oee.performance
          @machine_qualities[machine.name] = oee.quality
          @machine_availabilities[machine.name] = oee.availability
          @machine_oees[machine.name] = oee.oee
        end
      end
    end
  end
end
