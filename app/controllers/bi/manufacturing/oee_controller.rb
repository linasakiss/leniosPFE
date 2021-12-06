module Bi
  module Manufacturing
    class OeeController < BiController
      def index
        @machines = Machine.order(name: :asc).all
        @machine_performances = {}
        @machine_qualities = {}
        @machine_availabilities = {}

        @machines.each do |machine|
          performance_quality_rates = machine.productions.filtred_params(params).pluck(:performance, :duration, :quality)
          downtime_duration = machine.downtimes.unplanned.filtred_params(params).sum(:duration)
          sum_durations = performance_quality_rates.map { |rate| rate[1].to_f }.sum
          average_performance = performance_quality_rates.map { |rate| rate[0].to_f * rate[1].to_f }.sum / sum_durations unless sum_durations.zero?
          average_quality = performance_quality_rates.map { |rate| rate[2].to_f * rate[1].to_f }.sum / sum_durations unless  sum_durations.zero?
          @machine_performances[machine.name] = sum_durations.zero? ? 0 : average_performance.round(2)
          @machine_qualities[machine.name] = sum_durations.zero? ? 0 : average_quality.round(2)
          @machine_availabilities[machine.name] = sum_durations.zero? ? 0 : ((sum_durations / (sum_durations + downtime_duration)) * 100).round(2)
        end
      end
    end
  end
end
