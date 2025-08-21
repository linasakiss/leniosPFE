require 'axlsx'

class WorkordersXlsx
  def initialize(internal_workorders, external_workorders, current_company, filters)
    @internal_workorders = internal_workorders
    @external_workorders = external_workorders
    @current_company = current_company
    @filters = filters
    @current_date = Time.zone.now.strftime('%d/%m/%Y %H:%M')
  end

  def generate
    package = Axlsx::Package.new
    workbook = package.workbook

    # Styles
    styles = workbook.styles
    title_style  = styles.add_style(b: true, sz: 12)
    header_style = styles.add_style(b: true, bg_color: 'DDDDDD', alignment: { horizontal: :center })

    workbook.add_worksheet(name: 'Workorders') do |sheet|
      sheet.add_row [@current_company.name.to_s.upcase], style: title_style
      sheet.add_row [I18n.t('activerecord.pdfs.workorders_pdf.workorders_list')]
      sheet.add_row [I18n.t('activerecord.pdfs.workorders_pdf.created_at').to_s, @current_date]
      if @filters.present?
        area = Area.find_by(id: @filters['area_id'])
        sheet.add_row [I18n.t('activerecord.pdfs.workorders_pdf.status').to_s, @filters['status']]
        sheet.add_row [I18n.t('activerecord.pdfs.workorders_pdf.area').to_s, area&.name]
      end
      sheet.add_row []

      # Section Internal
      add_workorders_section(sheet, I18n.t('activerecord.pdfs.workorders_pdf.internal'), @internal_workorders, title_style, header_style)

      sheet.add_row []

      # Section External
      add_workorders_section(sheet, I18n.t('activerecord.pdfs.workorders_pdf.external'), @external_workorders, title_style, header_style)
    end

    package
  end

  private

  def add_workorders_section(sheet, title, workorders, title_style, header_style)
    sheet.add_row ["Workorders - #{title}"], style: title_style
    if workorders.blank?
      sheet.add_row [I18n.t('activerecord.pdfs.workorders_pdf.no_workorder_found')]
      return
    end
    headers = [
      I18n.t('activerecord.pdfs.workorders_pdf.number'),
      I18n.t('activerecord.pdfs.workorders_pdf.product'),
      I18n.t('activerecord.pdfs.workorders_pdf.quantity'),
      I18n.t('activerecord.pdfs.workorders_pdf.operation'),
      I18n.t('activerecord.pdfs.workorders_pdf.due_date'),
      I18n.t('activerecord.pdfs.workorders_pdf.machine'),
      I18n.t('activerecord.pdfs.workorders_pdf.status')
    ]
    sheet.add_row headers, style: header_style

    # Lignes de données
    workorders.each do |wo|
      sheet.add_row [
        wo&.order&.customized_number,
        wo.product.name,
        "#{wo.produced_quantity} / #{wo.quantity}",
        wo.current_operation&.name,
        wo.duedate&.strftime('%B %d %Y'),
        wo.machine.try(:name),
        wo.status
      ]
    end
  end
end
