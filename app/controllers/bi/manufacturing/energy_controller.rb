module Bi
  module Manufacturing
    class EnergyController < BiController
      before_action :find_formula, only: %i[general_counter_energy ratio_daily_consumed_electricity daily_general_counter_energy sensor_energy]

      def index
        @energy_sensors = Energy.where.not(sensor_type: 'general')
      end

      def daily_energy_consumption
        @energy_sensors = Energy.where.not(sensor_type: 'general')
      end

      def calculate_consumed_electricity(argument = {})
        Machine.new.calculate_consumed_electricity(params[:since], params[:till], argument)
      end

      def general_counter_energy
        @sorted_energy_consumptions_datapoints = calculate_consumed_electricity(machine_id: 0)
        @energy_consumptions_datapoints = calculate_consumed_electricity if @sorted_energy_consumptions_datapoints.empty?
        @energy_consumptions_datapoints&.each do |_name, datapoints|
          @general_counter_consumed_electricity = datapoints&.map { |_key, value| value }&.sum&.round(3)
        end
        @reference = t('activerecord.attributes.production.piece')
        @sum_quantity = Production.new.produced_quantity_between(params[:since], params[:till]).sum(:quantity)
        @average_consumed_electricity = @general_counter_consumed_electricity.to_f / @sum_quantity

        execute_energy_fromula

        render partial: 'general_counter_energy'
      end

      def sensor_energy
        @sorted_energy_consumptions_datapoints = calculate_consumed_electricity(sensor_id: params[:sensor_id])
        render partial: 'sensor_energy'
      end

      def ratio_daily_consumed_electricity
        sorted_energy_consumptions_datapoints = calculate_consumed_electricity(machine_id: 0)
        sorted_energy_consumptions_datapoints = calculate_consumed_electricity if sorted_energy_consumptions_datapoints.empty?
        @sum_quantity = Production.new.produced_quantity_between(params[:since], params[:till]).sum(:quantity)

        @average_daily_consumed_electricity = {}
        sorted_energy_consumptions_datapoints&.each do |_k, v|
          daily_data = v.group_by { |data| DateTime.parse(data[0]).strftime('%Y-%m-%d') }
          daily_data.each do |date, consumption_data|
            quantity = Production.new.produced_quantity_between(date.to_date.beginning_of_day, date.to_date.end_of_day).sum(:quantity)
            total_consumed_electricity = consumption_data.sum { |item| item[1] }
            @average_consumed_electricity = total_consumed_electricity.zero? || quantity.zero? ? 0 : total_consumed_electricity / quantity
            execute_energy_fromula
            @average_daily_consumed_electricity[date] = @average_consumed_electricity
          end
        end

        render partial: 'ratio_daily_consumed_electricity'
      end

      def daily_general_counter_energy
        machine_0_data = calculate_consumed_electricity(machine_id: 0)

        data_for_average = if machine_0_data.present?
                            machine_0_data
                          else
                            calculate_consumed_electricity
                          end

        productions = Production.new.produced_quantity_between(params[:since], params[:till])
        @sum_quantity = productions.sum(:quantity)

        @general_counter_consumed_electricity = data_for_average.values.flat_map { |points| points.map { |p| p[1].to_f } }.sum.round(3)

        @average_consumed_electricity = @sum_quantity.positive? ? (@general_counter_consumed_electricity / @sum_quantity) : 0

        @reference = t('activerecord.attributes.production.piece')

        execute_energy_fromula

        @daily_energy_grouped = machine_0_data.map do |_, datapoints|
          grouped = datapoints.group_by do |data|
            [DateTime.parse(data[0]).strftime('%Y-%m-%d'), data[2]]
          end

          grouped.transform_values do |items|
            items.sum { |item| item[1].to_f }
          end.map { |(date, unit), value| [date, value, unit] }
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

      def export_pdf
        general_counter_datapoints = calculate_consumed_electricity(machine_id: 0)
        general_counter_consumed_electricity = general_counter_datapoints&.values&.flatten(1)&.map { |_key, value, _id| value }&.sum&.round(3) || 0
        sum_quantity_general = Production.new.produced_quantity_between(params[:since], params[:till]).sum(:quantity)
        average_consumed_electricity_general = sum_quantity_general.zero? ? 0 : general_counter_consumed_electricity.to_f / sum_quantity_general

        general_counter_data = {
          general_counter_consumed_electricity: general_counter_consumed_electricity,
          sum_quantity: sum_quantity_general,
          average_consumed_electricity: average_consumed_electricity_general,
          reference: t('activerecord.attributes.production.piece')
        }

        ratio_daily_datapoints = calculate_consumed_electricity(machine_id: 0)
        average_daily_consumed_electricity_ratio = {}
        ratio_daily_datapoints&.each do |_k, v|
          daily_data = v.group_by { |data| DateTime.parse(data[0]).strftime('%Y-%m-%d') }
          daily_data.each do |date, consumption_data|
            quantity = Production.new.produced_quantity_between(date.to_date.beginning_of_day, date.to_date.end_of_day).sum(:quantity)
            total_consumed_electricity = consumption_data.sum { |item| item[1] }
            avg_value = total_consumed_electricity.zero? || quantity.zero? ? 0 : total_consumed_electricity / quantity
            average_daily_consumed_electricity_ratio[date] = avg_value
          end
        end
        ratio_daily_data = {
          average_daily_consumed_electricity: average_daily_consumed_electricity_ratio
        }

        energy_sensors = Energy.where.not(sensor_type: 'general')
        sensor_energies_data = []
        energy_sensors.each do |energy_sensor|
          sensor_datapoints = calculate_consumed_electricity(sensor_id: energy_sensor.id)
          total_sensor_consumed_electricity = sensor_datapoints&.values&.flatten(1)&.map { |_key, value, _id| value }&.sum&.round(3) || 0

          daily_energy_consumption_sensor = sensor_datapoints&.map do |k, v|
            { k => v.group_by { |data| [DateTime.parse(data[0]).strftime('%Y-%m-%d'), data[2]] }.transform_values { |data_per_day| data_per_day.sum { |item| item[1] } }.map { |key, value| [key[0], value, key[1]] } }
          end

          daily_energy_grouped_sensor = daily_energy_consumption_sensor&.each_with_index&.map do |energy_data, index|
            energy_data.keys.map { |date| [date, daily_energy_consumption_sensor[index][date]] }
          end&.flatten(1)&.to_h

          sensor_energies_data << {
            sensor_name: energy_sensor.name,
            total_consumed_electricity: total_sensor_consumed_electricity,
            daily_energy_grouped: daily_energy_grouped_sensor
          }
        end

        all_energy_data = {
          general_counter: general_counter_data,
          ratio_daily_consumed_electricity: ratio_daily_data,
          sensor_energies: sensor_energies_data
        }

        since_date = params[:since].presence
        till_date = params[:till].presence

        pdf = EnergyPdf.new(
          current_company,
          all_energy_data,
          since_date,
          till_date
        )

        send_data pdf.render,
                  filename: "energy_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.pdf",
                  type: 'application/pdf',
                  disposition: 'inline'
      end

      def export_xlsx
        general_counter_datapoints = calculate_consumed_electricity(machine_id: 0)
        general_counter_consumed_electricity = general_counter_datapoints&.values&.flatten(1)&.map { |_key, value, _id| value }&.sum&.round(3) || 0
        sum_quantity_general = Production.new.produced_quantity_between(params[:since], params[:till]).sum(:quantity)
        average_consumed_electricity_general = sum_quantity_general.zero? ? 0 : general_counter_consumed_electricity.to_f / sum_quantity_general

        general_counter_data = {
          general_counter_consumed_electricity: general_counter_consumed_electricity,
          sum_quantity: sum_quantity_general,
          average_consumed_electricity: average_consumed_electricity_general,
          reference: t('activerecord.attributes.production.piece')
        }

        ratio_daily_datapoints = calculate_consumed_electricity(machine_id: 0)
        average_daily_consumed_electricity_ratio = {}
        ratio_daily_datapoints&.each do |_k, v|
          daily_data = v.group_by { |data| DateTime.parse(data[0]).strftime('%Y-%m-%d') }
          daily_data.each do |date, consumption_data|
            quantity = Production.new.produced_quantity_between(date.to_date.beginning_of_day, date.to_date.end_of_day).sum(:quantity)
            total_consumed_electricity = consumption_data.sum { |item| item[1] }
            avg_value = total_consumed_electricity.zero? || quantity.zero? ? 0 : total_consumed_electricity / quantity
            average_daily_consumed_electricity_ratio[date] = avg_value
          end
        end
        ratio_daily_data = {
          average_daily_consumed_electricity: average_daily_consumed_electricity_ratio
        }

        energy_sensors = Energy.where.not(sensor_type: 'general')
        sensor_energies_data = []
        energy_sensors.each do |energy_sensor|
          sensor_datapoints = calculate_consumed_electricity(sensor_id: energy_sensor.id)
          total_sensor_consumed_electricity = sensor_datapoints&.values&.flatten(1)&.map { |_key, value, _id| value }&.sum&.round(3) || 0

          daily_energy_consumption_sensor = sensor_datapoints&.map do |k, v|
            { k => v.group_by { |data| [DateTime.parse(data[0]).strftime('%Y-%m-%d'), data[2]] }.transform_values { |data_per_day| data_per_day.sum { |item| item[1] } }.map { |key, value| [key[0], value, key[1]] } }
          end

          daily_energy_grouped_sensor = daily_energy_consumption_sensor&.each_with_index&.map do |energy_data, index|
            energy_data.keys.map { |date| [date, daily_energy_consumption_sensor[index][date]] }
          end&.flatten(1)&.to_h

          sensor_energies_data << {
            sensor_name: energy_sensor.name,
            total_consumed_electricity: total_sensor_consumed_electricity,
            daily_energy_grouped: daily_energy_grouped_sensor
          }
        end

        all_energy_data = {
          general_counter: general_counter_data,
          ratio_daily_consumed_electricity: ratio_daily_data,
          sensor_energies: sensor_energies_data
        }

        xlsx = EnergyXlsx.new(all_energy_data)
        send_data xlsx.generate,
                  filename: "energy_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.xlsx",
                  type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                  disposition: 'attachment'
      end

      private

      def find_formula
        @energy_formula = Formula.find_by(formula_type: 'Energy')&.formula
      end

      def execute_energy_fromula
        instance_eval(@energy_formula) if @energy_formula
      end
    end
  end
end
