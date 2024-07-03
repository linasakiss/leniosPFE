module Bi
  module Manufacturing
    class OeeController < BiController
      def index
        @machines = Machine.undeleted_machine.order(name: :asc).all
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
          if @machine_oees[machine.name] > 100
            @machine_oees[machine.name] = 100
          end
        end
      end

      def oee_time
        @machines = Machine.undeleted_machine.order(name: :asc).all
        @machine_oees = {}

        @machines.each do |machine|
          oee = Oee::OeeTime.new(@current_company, machine, params)
          @machine_oees[machine.name] = oee.oee
        end
      end
    end
  end
end
