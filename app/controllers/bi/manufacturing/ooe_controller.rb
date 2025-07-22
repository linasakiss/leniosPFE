module Bi
  module Manufacturing
    class OoeController < BiController
      def index
        selected_machine_ids = Array.wrap(params[:machine_ids]).reject(&:blank?)
        selected_area_id = params[:area_id].presence

        if selected_area_id
          area = Area.includes(:machines).find_by(id: selected_area_id)
          @areas = [area].compact
          @machines = if selected_machine_ids.any?
                        area.machines.undeleted_machine.where(id: selected_machine_ids)
                      else
                        area.machines.undeleted_machine.order(name: :asc)
                      end
        else
          @areas = Area.includes(:machines).order(name: :asc)
          @machines = Machine.undeleted_machine.order(name: :asc)
        end
        machine_ids = @machines.map(&:id)

        downtimes = Downtime.where(machine_id: machine_ids).filtred_params(@filter_params)
        productions = Production.where(machine_id: machine_ids).filtred_params(@filter_params)

        downtimes_by_machine = downtimes.group_by(&:machine_id)
        productions_by_machine = productions.group_by(&:machine_id)

        @machine_performances = {}
        @machine_qualities = {}
        @machine_availabilities = {}
        @machine_ooes = {}

        @machines.each do |machine|
          ooe = Ooe::Calculation.new(@current_company, machine, params, downtimes: downtimes_by_machine[machine.id] || [], productions: productions_by_machine[machine.id] || [])
          @machine_performances[machine.name] = ooe.performance
          @machine_qualities[machine.name] = ooe.quality
          @machine_availabilities[machine.name] = ooe.availability
          @machine_ooes[machine.name] = [ooe.ooe, 100].min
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
