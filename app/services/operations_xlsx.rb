class OperationsXlsx
  include SpreadsheetArchitect

  def initialize(charts_data, machines)
    @charts_data = charts_data
    @machines = machines
  end

  def generate
    SpreadsheetArchitect.to_xlsx(
      headers: headers,
      data: data
    )
  end

  private

  def headers
    %w[
      Machine
      Operation
      Quantity
      Duration
    ]
  end

  def data
    rows = []
    @machines.each do |machine|
      machine_data = @charts_data[machine.id]
      next unless machine_data

      machine_data[:operations].each do |op_data|
        rows << [
          machine.name,
          op_data[:operation].name,
          op_data[:quantity_sum],
          op_data[:duration_sum]
        ]
      end
    end
    rows
  end
end
