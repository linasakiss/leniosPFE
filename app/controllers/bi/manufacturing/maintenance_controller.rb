module Bi
  module Manufacturing
    class MaintenanceController < BiController
      def index
        @areas = Area.includes(machines: [:productions, { downtimes: :downtime_category }])

        @charts_by_area = {}
        @line_charts_by_area = {}

        @areas.each do |area|
          mttr_data = {}
          mtbf_data = {}
          line_mttr = Hash.new(0)
          line_mtbf = Hash.new(0)

          area.machines.each do |machine|
            maint_downtimes = machine.downtimes.filtred_params(params).select do |d|
              d.downtime_category&.data&.dig('is_maintenance') == true
            end

            productions = machine.productions.filtred_params(params)

            failures = maint_downtimes.count
            total_repair = maint_downtimes.sum(&:duration).to_f
            total_run = productions.sum(&:duration).to_f

            mttr_data[machine.name] = failures.positive? ? (total_repair / failures).round(2) : 0
            mtbf_data[machine.name] = failures.positive? ? (total_run / failures).round(2) : 0

            maint_downtimes.group_by { |d| d.end_datetime.to_date }.each do |date, dts|
              repair_time = dts.sum(&:duration).to_f
              count = dts.count
              run_time = productions.where('date::date = ?', date).sum(&:duration).to_f

              line_mttr[date] += count.positive? ? (repair_time / count).round(2) : 0
              line_mtbf[date] += count.positive? ? (run_time / count).round(2) : 0
            end
          end

          @charts_by_area[area.name] = [
            { name: 'MTTR', data: mttr_data },
            { name: 'MTBF', data: mtbf_data }
          ]

          @line_charts_by_area[area.name] = [
            { name: 'MTTR', data: line_mttr.sort.to_h },
            { name: 'MTBF', data: line_mtbf.sort.to_h }
          ]
        end
      end
    end
  end
end
