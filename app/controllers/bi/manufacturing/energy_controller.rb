module Bi
  module Manufacturing
    class EnergyController < BiController
      def index
        @energy_sensors = Energy.where.not(sensor_type: 'general')
      end

      def general_counter_energy
        @sorted_energy_consumptions_datapoints = Machine.new.calculate_consumed_electricity(params[:since], params[:till], machine_id: 0)
        @consumed_electricity_per_productions = Production.new.calculate_consumed_electricity_per_productions(params[:since], params[:till])
        @sum_quantity = @consumed_electricity_per_productions[:sum_quantity]
        @average_consumed_electricity = @consumed_electricity_per_productions[:average_consumed_electricity]
        render partial: 'general_counter_energy'
      end

      def sensor_energy
        @sorted_energy_consumptions_datapoints = Machine.new.calculate_consumed_electricity(params[:since], params[:till], sensor_id: params[:sensor_id])
        render partial: 'sensor_energy'
      end
    end
  end
end
