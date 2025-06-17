module Bi
  module Manufacturing
    class AreasController < BiController
      def index
        @areas = Area.order(:name)
        @area = Area.find_by(id: params[:area_id]) || @areas.first

        @machines = @area.present? ? Machine.undeleted_machine.where(area: @area).order(:name) : []
        @machine_oee_ooe_data = []
        @machine_qualities = {}
        @machine_performances = {}
        @machine_availabilities = {}
        @machine_occupency = {}

        @machines.each do |machine|
          oee = Oee::Calculation.new(@current_company, machine, params)
          ooe = Ooe::Calculation.new(@current_company, machine, params)

          @machine_oee_ooe_data << {
            name: machine.name,
            OEE: [oee.oee, 100].min,
            OOE: [ooe.ooe, 100].min
          }
          @machine_qualities[machine.name] = oee.quality.round(2)
          @machine_performances[machine.name] = oee.performance
          @machine_availabilities[machine.name] = oee.availability
          @machine_occupency[machine.name] = oee.occupency
        end
      end

      def area_machine
        @area = Area.find(params[:id])

        respond_to do |format|
          format.turbo_stream { render partial: 'bi/manufacturing/area/area_machine', locals: { area: @area } }
          format.html
        end
      end
    end
  end
end
