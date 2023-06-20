module Bi
  module Manufacturing
    class EnergyController < BiController
      def index
        @energy_sensors = Energy.where.not(sensor_type: 'general')
      end

      def daily_energy_consumption
        @energy_sensors = Energy.where.not(sensor_type: 'general')
      end

      def calculate_consumed_electricity(argument)
        Machine.new.calculate_consumed_electricity(params[:since], params[:till], argument)
      end

      def general_counter_energy
        @sorted_energy_consumptions_datapoints = calculate_consumed_electricity(machine_id: 0)
        @sorted_energy_consumptions_datapoints&.each do |_name, datapoints|
          @general_counter_consumed_electricity = datapoints&.map { |_key, value| value }&.sum&.round(3)
        end
        energy_formula = Formula.find_by(formula_type: 'Energy')&.formula
        @reference = energy_formula ? instance_eval(energy_formula)[:reference] : t('activerecord.attributes.production.piece')

        @quantity_unit = energy_formula ? " (#{@reference})" : ''
        @sum_quantity = Production.new.produced_quantity_between(params[:since], params[:till]).sum(:quantity)
        @average_consumed_electricity = @general_counter_consumed_electricity.to_f / @sum_quantity
        @average_consumed_electricity *= instance_eval(energy_formula)[:ratio_coefficient] if energy_formula

        render partial: 'general_counter_energy'
      end

      def sensor_energy
        @sorted_energy_consumptions_datapoints = calculate_consumed_electricity(sensor_id: params[:sensor_id])
        render partial: 'sensor_energy'
      end

      def ratio_daily_consumed_electricity
        sorted_energy_consumptions_datapoints = calculate_consumed_electricity(machine_id: 0)
        @sum_quantity = Production.new.produced_quantity_between(params[:since], params[:till]).sum(:quantity)

        @average_daily_consumed_electricity = {}
        energy_formula = Formula.find_by(formula_type: 'Energy')&.formula

        sorted_energy_consumptions_datapoints&.each do |_k, v|
          daily_data = v.group_by { |data| DateTime.parse(data[0]).strftime('%Y-%m-%d') }

          daily_data.each do |date, consumption_data|
            quantity = Production.new.produced_quantity_between(date.to_date.beginning_of_day, date.to_date.end_of_day).sum(:quantity)
            total_consumed_electricity = consumption_data.sum { |item| item[1] }
            average_consumed_electricity = total_consumed_electricity.zero? || quantity.zero? ? 0 : total_consumed_electricity / quantity
            average_consumed_electricity *= instance_eval(energy_formula)[:ratio_coefficient] if energy_formula
            @average_daily_consumed_electricity[date] = average_consumed_electricity
          end
        end

        render partial: 'ratio_daily_consumed_electricity'
      end

      def daily_general_counter_energy
        sorted_energy_consumptions_datapoints = calculate_consumed_electricity(machine_id: 0)
        productions = Production.new.produced_quantity_between(params[:since], params[:till])
        @sum_quantity = productions.sum(:quantity)
        energy_formula = Formula.find_by(formula_type: 'Energy')&.formula
        @reference = energy_formula ? instance_eval(energy_formula)[:reference] : t('activerecord.attributes.production.piece')

        sorted_energy_consumptions_datapoints&.each do |_name, datapoints|
          @general_counter_consumed_electricity = datapoints&.map { |_key, value| value }&.sum&.round(3)
        end
        @average_consumed_electricity = @general_counter_consumed_electricity.to_f / @sum_quantity
        @average_consumed_electricity *= instance_eval(energy_formula)[:ratio_coefficient] if energy_formula

        daily_energy_consumption = sorted_energy_consumptions_datapoints&.map do |k, v|
          { k => v.group_by { |data| [DateTime.parse(data[0]).strftime('%Y-%m-%d'), data[2]] }.transform_values { |data_per_day| data_per_day.sum { |item| item[1] } }.map { |key, value| [key[0], value, key[1]] } }
        end

        @daily_energy_grouped = daily_energy_consumption&.each_with_index&.map do |energy_data, index|
          energy_data.keys.map { |date| [date, daily_energy_consumption[index][date]] }
        end

        render partial: 'daily_general_counter_energy'
      end

      def daily_energy_sensor
        sorted_energy_consumptions_datapoints = calculate_consumed_electricity(sensor_id: params[:sensor_id])
        daily_energy_consumption = sorted_energy_consumptions_datapoints&.map do |k, v|
          { k => v.group_by { |data| [DateTime.parse(data[0]).strftime('%Y-%m-%d'), data[2]] }.transform_values { |data_per_day| data_per_day.sum { |item| item[1] } }.map { |key, value| [key[0], value, key[1]] } }
        end

        @daily_energy_grouped = daily_energy_consumption&.each_with_index&.map do |energy_data, index|
          energy_data.keys.map { |date| [date, daily_energy_consumption[index][date]] }
        end

        render partial: 'daily_energy_sensor'
      end
    end
  end
end
