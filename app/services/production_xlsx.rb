class ProductionXlsx
  include SpreadsheetArchitect

  def initialize(production)
    @production = production
  end

  def generate
    SpreadsheetArchitect.to_xlsx(
      headers: [], # We define headers manually in the data
      data: full_data
    )
  end

  private

  def full_data
    [
      ['Production Overview'],
      main_headers,
      *main_data,
      [''],
      ['Downtimes'],
      downtimes_headers,
      *downtimes_data,
      [''],
      ['Consumed Articles'],
      consumed_articles_headers,
      *consumed_articles_data
    ]
  end

  def main_headers
    [
      'Workorder', 'Order', 'Machine', 'Responsible',
      'Machine Cost', 'Labor Cost', 'Energy Cost', 'Downtime Cost',
      'Quantity', 'Conforming Quantity', 'Non-Conforming Quantity'
    ]
  end

  def main_data
    [[
      @production.workorder&.number || '-',
      @production.order&.beautiful_number || '-',
      @production.machine&.name || '-',
      @production.user&.full_name || '-',
      @production.calculate_machine_cost&.round(2) || 0,
      @production.operator_allocations_cost&.round(2) || 0,
      @production.consumed_electricity_cost&.round(2) || 0,
      @production.downtime_machine_cost&.round(2) || 0,
      @production.total_quantity || 0,
      @production.quantity || 0,
      @production.defective_quantity || 0
    ]]
  end

  def downtimes_headers
    ['Issue', 'Start Time', 'End Time', 'Planned', 'Duration (h)', 'Machine']
  end

  def downtimes_data
    return [['No downtimes']] if @production.downtimes.empty?

    @production.downtimes.map do |d|
      [
        d.downtime_issue&.slug || '-',
        d.started_at&.strftime('%F %T') || '-',
        d.end_datetime&.strftime('%F %T') || '-',
        d.planned ? 'Yes' : 'No',
        d.duration.to_f.round(2),
        d.machine&.name || '-'
      ]
    end
  end

  def consumed_articles_headers
    ['Product', 'Quantity', 'Cost', 'Unit', 'Scrap Rate (%)', 'Batch']
  end

  def consumed_articles_data
    return [['No consumed articles']] if @production.consumed_articles.empty?

    @production.consumed_articles.map do |ca|
      batch = if ca.product&.productions&.size.to_i < 2
                ca.product&.productions&.first&.batch&.number || 'Temp'
              else
                'Multiple'
              end

      [
        ca.product&.name || '-',
        ca.quantity.to_f.round(5),
        ca.cost.to_f.round(3),
        ca.unit || '-',
        "#{ca.scrap_rate || 0} %",
        batch
      ]
    end
  end
end
