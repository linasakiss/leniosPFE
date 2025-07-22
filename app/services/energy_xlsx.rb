class EnergyXlsx
  include SpreadsheetArchitect

  def initialize(all_energy_data)
    @all_energy_data = all_energy_data
  end

  def generate
    SpreadsheetArchitect.to_xlsx(
      headers: [],
      data: full_data
    )
  end

  private

  def full_data
    rows = []
    # General Counter Section
    general = @all_energy_data[:general_counter]
    rows << ['General Counter Energy']
    rows << ['Total Consumed Electricity', general[:general_counter_consumed_electricity]]
    rows << ['Total Produced Quantity', general[:sum_quantity]]
    rows << ['Average Consumed Electricity per Piece', general[:average_consumed_electricity]]
    rows << ['Reference', general[:reference]]
    rows << ['']

    # Daily Ratio Section
    ratio = @all_energy_data[:ratio_daily_consumed_electricity][:average_daily_consumed_electricity]
    rows << ['Average Daily Consumed Electricity']
    rows << ['Date', 'Average Consumed Electricity']
    ratio.each do |date, avg|
      rows << [date, avg]
    end
    rows << ['']

    # Sensor Energies Section
    rows << ['Sensor Energies']
    sensor_energies = @all_energy_data[:sensor_energies]
    sensor_energies.each do |sensor|
      rows << ["Sensor: #{sensor[:sensor_name]}"]
      rows << ['Total Consumed Electricity', sensor[:total_consumed_electricity]]
      rows << ['Date', 'Consumed Electricity', 'Sensor ID']
      if sensor[:daily_energy_grouped].present?
        sensor[:daily_energy_grouped].each do |date, data|
          # data is an array: [date, value, sensor_id]
          rows << if data.is_a?(Array) && data.size == 3
                    data
                  elsif data.is_a?(Array)
                    [date, *data]
                  else
                    [date, data]
                  end
        end
      end
      rows << ['']
    end
    rows
  end
end
