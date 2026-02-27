class ProductionXlsx
  include SpreadsheetArchitect

  def initialize(production, current_company)
    @production = production
    @current_company = current_company
  end

  def generate
    SpreadsheetArchitect.to_xlsx(
      headers: [],
      data: full_data
    )
  end

  private

  def full_data
    [
      [I18n.t('manufacturing.productions.show.panel_heading')],
      main_headers,
      *main_data,
      [''],
      [I18n.t('manufacturing.machines.downtimes.downtimes')],
      downtimes_headers,
      *downtimes_data,
      [''],
      [I18n.t('manufacturing.productions.consumed_articles.title')],
      consumed_articles_headers,
      *consumed_articles_data
    ]
  end

  def main_headers
    [
      current_company.batch_number.presence || I18n.t('activerecord.attributes.production.number'), I18n.t('activerecord.models.workorder'), I18n.t('activerecord.attributes.production.order'), I18n.t('activerecord.attributes.production.machine'), I18n.t('activerecord.attributes.production.operator'),
      I18n.t('manufacturing.productions.show.machine_cost'), I18n.t('manufacturing.productions.show.labor_cost'), I18n.t('manufacturing.productions.show.energy_cost'), I18n.t('manufacturing.productions.show.downtime_machine_cost'),
      current_company.quantity.presence || I18n.t('activerecord.attributes.production.quantity'), @current_company.defective_quantity.presence || I18n.t('activerecord.attributes.production.defective_quantity')
    ]
  end

  def main_data
    [[
      @production.number,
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
    [I18n.t('activerecord.attributes.downtime.downtime_issue'), I18n.t('activerecord.pdfs.production_pdf.start_time'), I18n.t('activerecord.attributes.downtime.end_datetime'), I18n.t('activerecord.attributes.downtime.planned'), I18n.t('activerecord.attributes.downtime.duration'), I18n.t('activerecord.attributes.downtime.machine')]
  end

  def downtimes_data
    return [[I18n.t('manufacturing.machines.downtimes.no_downtimes')]] if @production.downtimes.empty?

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
    [I18n.t('activerecord.attributes.consumed_article.product'), I18n.t('activerecord.attributes.consumed_article.quantity'), I18n.t('activerecord.attributes.consumed_article.cost'), I18n.t('activerecord.attributes.consumed_article.unit'), I18n.t('activerecord.attributes.consumed_article.scrap_rate'), I18n.t('activerecord.attributes.consumed_article.batch')]
  end

  def consumed_articles_data
    return [[I18n.t('manufacturing.productions.consumed_articles.nothing_consumed')]] if @production.consumed_articles.empty?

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

  def current_company
    Company.find_by(subdomain: Apartment::Tenant.current)
  end
end
