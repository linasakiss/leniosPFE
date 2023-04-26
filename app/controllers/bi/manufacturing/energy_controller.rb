module Bi
  module Manufacturing
    class EnergyController < BiController
      def index
        @energy_sensors = Energy.where.not(sensor_type: 'general')
      end

      def general_counter_energy
        @sorted_energy_consumptions_datapoints = Machine.new.calculate_consumed_electricity(params[:since], params[:till], machine_id: 0)
        render partial: 'general_counter_energy'
      end

      def sensor_energy
        @sorted_energy_consumptions_datapoints = Machine.new.calculate_consumed_electricity(params[:since], params[:till], sensor_id: params[:sensor_id])
        render partial: 'sensor_energy'
      end
    end
  end
end
