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
        @machine_non_conform_qualities_rate = {}
        @machine_occupency = {}

        @machines.each do |machine|
          oee = Oee::Calculation.new(@current_company, machine, area_params)
          ooe = Ooe::Calculation.new(@current_company, machine, area_params)

          @machine_oee_ooe_data << {
            name: machine.name,
            OEE: [oee.oee, 100].min,
            OOE: [ooe.ooe, 100].min,
            OEE_target: machine.oee.to_f,
            OOE_target: machine.ooe.to_f
          }
          @machine_qualities[machine.name] = oee.quality.round(2)
          @machine_performances[machine.name] = oee.performance
          @machine_availabilities[machine.name] = oee.availability

          @machine_non_conform_qualities_rate[machine.name] = {
            value: (100 - oee.quality.round(2)).round(2),
            target: machine.non_conformity_threshold.to_f
          }
          @machine_occupency[machine.name] = oee.occupency
        end
        @downtime_data = downtime_duration_by_machine_and_category(@machines)
        @category_downtime_chart_data = flatten_to_category_duration(@downtime_data)
      end

      def area_machine
        @area = Area.find(params[:id])

        respond_to do |format|
          format.turbo_stream { render partial: 'bi/manufacturing/area/area_machine', locals: { area: @area } }
          format.html
        end
      end

      private

      def downtime_duration_by_machine_and_category(machines)
        downtimes = fetch_downtimes(machines)
        group_downtimes_by_machine(downtimes)
      end

      def fetch_downtimes(machines)
        Downtime
          .includes(:machine, :downtime_issue, :downtime_category)
          .where(machine_id: machines.map(&:id))
          .normal_downtime
      end

      def group_downtimes_by_machine(downtimes)
        result = {}

        downtimes.group_by(&:machine).each do |machine, dts|
          result[machine.name] ||= {}
          group_downtimes_by_category(machine, dts, result)
        end

        result
      end

      def group_downtimes_by_category(machine, downtimes, result)
        downtimes.group_by(&:downtime_category).each do |category, dts_by_cat|
          result[machine.name][category&.name || 'Uncategorized'] ||= {}
          group_downtimes_by_issue(category, dts_by_cat, result[machine.name])
        end
      end

      def group_downtimes_by_issue(category, downtimes, machine_result)
        downtimes.group_by(&:downtime_issue).each do |issue, dts_by_issue|
          issue_name = issue&.name || issue&.slug || 'Unknown issue'
          machine_result[category&.name || 'Uncategorized'][issue_name] =
            dts_by_issue.sum(&:duration).round(2)
        end
      end

      def flatten_to_category_duration(data)
        data.transform_values do |category_data|
          category_data.transform_values(&:values).transform_values { |arr| arr.sum.round(2) }
        end
      end

      def area_params
        params.permit(:since, :till).to_h
      end
    end
  end
end
