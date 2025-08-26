class WorkordersPdf < Prawn::Document
  include ActionView::Helpers::NumberHelper
  include Rails.application.routes.url_helpers

  def initialize(internal_workorders, external_workorders, view_context, current_company, filters)
    super(page_size: 'A4', page_layout: :landscape, margin: [50, 50, 50, 70])

    @view = view_context
    @internal_workorders = internal_workorders
    @external_workorders = external_workorders
    @current_company = current_company
    @filters = filters
    @current_date = Time.zone.now.strftime('%d/%m/%Y %H:%M')
    @text_size = 9
    @header_size = 16
    @caption_size = 9

    header
    body(I18n.t('activerecord.pdfs.workorders_pdf.internal'), @internal_workorders)
    move_down 20
    body(I18n.t('activerecord.pdfs.workorders_pdf.external'), @external_workorders)
    footer
  end

  def header
    stroke_horizontal_rule
    move_down 5

    logo_path = Rails.root.join('app/assets/images/logo_v2.png')
    logo_width = 70
    logo_height = 70
    logo_cell = if File.exist?(logo_path)
                  { image: logo_path, image_width: logo_width, image_height: logo_height }
                else
                  { content: '<b>LOGO MISSING</b>', size: @caption_size, inline_format: true }
                end

    title_cell = "<b>#{@current_company.name.to_s.upcase.encode('UTF-8')}</b>\n" \
                 "<font size='#{@header_size - 2}'><b>#{I18n.t('activerecord.pdfs.workorders_pdf.workorders_list')}</b></font>"

    right_content = []
    if @filters.present?
      area = Area.find_by(id: @filters['area_id'])
      right_content << "#{I18n.t('activerecord.pdfs.workorders_pdf.status')} : #{@filters['status']}"
      right_content << "#{I18n.t('activerecord.pdfs.workorders_pdf.area')} : #{area&.name}"
    end
    right_content << "#{I18n.t('activerecord.pdfs.workorders_pdf.created_at')} : #{@current_date}"

    total_width = bounds.width
    title_width = total_width * 0.5
    right_width = total_width - logo_width - 10 - title_width

    table([[logo_cell, { content: title_cell, inline_format: true, align: :center }, { content: right_content.join("\n"), inline_format: true, align: :right }]],
          column_widths: [logo_width + 10, title_width, right_width]) do
      cells.borders = []
      cells.padding = 4
      columns(0..2).valign = :middle
    end

    move_down 5
    stroke_horizontal_rule
    move_down 10
  end

  def body(title, workorders)
    text "#{I18n.t('activerecord.pdfs.workorders_pdf.workorders')} #{title}", size: 14, style: :bold, align: :center
    move_down 10

    return text I18n.t('activerecord.pdfs.workorders_pdf.no_workorder_found'), style: :italic, size: @text_size if workorders.blank?

    table_headers = [
      I18n.t('activerecord.pdfs.workorders_pdf.number'),
      I18n.t('activerecord.pdfs.workorders_pdf.product'),
      I18n.t('activerecord.pdfs.workorders_pdf.quantity'),
      I18n.t('activerecord.pdfs.workorders_pdf.operation'),
      I18n.t('activerecord.pdfs.workorders_pdf.due_date'),
      I18n.t('activerecord.pdfs.workorders_pdf.machine'),
      I18n.t('activerecord.pdfs.workorders_pdf.status')
    ]

    table_data = [table_headers] + workorders.map do |wo|
      [
        wo&.order&.customized_number,
        wo.product.name,
        wo.produced_quantity / wo.quantity,
        wo.current_operation&.name,
        wo.duedate&.strftime('%B %d %Y'),
        wo.machine.try(:name),
        wo.status
      ]
    end

    total_width = bounds.width
    column_widths = {
      0 => total_width - (130 + 100 + 130 + 90 + 110 + 70),
      1 => 130,
      2 => 100,
      3 => 130,
      4 => 90,
      5 => 110,
      6 => 70
    }

    table(table_data, header: true, column_widths: column_widths) do
      row(0).font_style = :bold
      row(0).background_color = 'DDDDDD'
      row(0).align = :center
      row(0).valign = :middle

      self.row_colors = %w[FFFFFF F9F9F9]
      self.cell_style = {
        borders: [:bottom],
        border_width: 0.5,
        border_color: 'CCCCCC',
        padding: [4, 4, 4, 4],
        size: @text_size
      }

      columns([0, 1, 2, 3, 5]).align = :center
      columns([4]).align = :center
    end
  end

  def footer
    number_pages 'Page <page> / <total>', { at: [bounds.right - 100, 0], width: 100, align: :right, size: @caption_size }
  end
end
