module Bi
  module Manufacturing
    class OoeController < BiController
      def index
        @machines = Machine.undeleted_machine.order(name: :asc).all
        @machine_performances = {}
        @machine_qualities = {}
        @machine_availabilities = {}
        @machine_ooes = {}
        @areas = Area.includes(:machines).order(name: :asc).all

        @machines.order(:sort).each do |machine|
          ooe = Ooe::Calculation.new(@current_company, machine, params)
          @machine_performances[machine.name] = ooe.performance
          @machine_qualities[machine.name] = ooe.quality
          @machine_availabilities[machine.name] = ooe.availability
          @machine_ooes[machine.name] = ooe.ooe
          if @machine_ooes[machine.name] > 100
            @machine_ooes[machine.name] = 100
          end
        end
      end

      def ooe_time
        @machines = Machine.undeleted_machine.order(:sort).all
        @machine_ooes = {}

        @machines.order(:sort).each do |machine|
          ooe = Ooe::OoeTime.new(@current_company, machine, params)
          @machine_ooes[machine.name] = ooe.ooe
        end
      end
    end
  end
end
