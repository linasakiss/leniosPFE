module Bi
  module Manufacturing
    class EnergyController < BiController
      def index
        @energys = Energy.all
      end

      def general_counter_energy
        @sorted_energy_consumptions_datapoints = Machine.new.calculate_consumed_electricity(params[:since], params[:till], machine_id: 0)
        render partial: 'general_counter_energy'
      end
    end
  end
end
