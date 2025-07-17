class OperatorsXlsx
  include SpreadsheetArchitect

  def initialize(machines_with_allocations, current_company)
    @machines_with_allocations = machines_with_allocations
    @current_company = current_company
  end

  def generate
    SpreadsheetArchitect.to_xlsx(
      headers: headers,
      data: data
    )
  end

  private

  def headers
    [
      'Area',
      'Machine',
      'Operator',
      'Present',
      'Absent',
      'Presence Rate (%)'
    ]
  end

  def data
    rows = []
    @machines_with_allocations.each do |area, machines|
      machines.each do |machine_data|
        machine = machine_data[:machine]
        machine_data[:operator_allocations].each do |operator, durations|
          total = durations[:total_duration].to_f
          absent = durations[:absent_duration].to_f
          present = total - absent
          rate = total.positive? ? (present / total * 100).round(2) : 0
          rows << [
            area&.name || '-',
            machine.name,
            operator.full_name,
            float_to_duration(present),
            float_to_duration(absent),
            rate
          ]
        end
      end
    end
    rows
  end

  def float_to_duration(float)
    hours = float.to_i
    minutes = ((float - hours) * 60).round
    format('%02d:%02d', hours, minutes)
  end
end
