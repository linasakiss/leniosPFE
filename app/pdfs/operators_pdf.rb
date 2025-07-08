class OperatorsPdf < Prawn::Document
  include ActionView::Helpers::NumberHelper
  include ApplicationHelper
  include Rails.application.routes.url_helpers

  def initialize(machines_with_allocations, view_context, current_company)
    super(top_margin: 50, page_size: 'A4', page_layout: :portrait)
    @view = view_context
    @machines_with_allocations = machines_with_allocations

    @current_company = current_company
    @since_date = view_context.params[:since]
    @till_date = view_context.params[:till]
    @current_date = I18n.l(Time.zone.now, format: :short)
    @text_size = 10
    @header_size = 14

    font_families.update('OpenSans' => {
                           normal: Rails.root.join('app/assets/fonts/OpenSans-Regular.ttf'),
                           bold: Rails.root.join('app/assets/fonts/OpenSans-Bold.ttf')
                         }) rescue nil

    font('OpenSans') rescue nil

    header
    machines_section
  end

  def header
    stroke_horizontal_rule
    move_down 6

    logo_path = Rails.root.join('app/assets/images/logo.png')
    logo_width = 70
    logo_cell = if File.exist?(logo_path)
                  { image: logo_path, image_width: logo_width, image_height: logo_width }
                else
                  { content: '<b>LOGO</b>', inline_format: true, size: @text_size }
                end

    title = "<b>#{@current_company.name.to_s.upcase}</b>\n" \
            "<font size='#{@header_size - 2}'><b>#{I18n.t('backend.breadcrumb.operators.index')}</b></font>"

    right = []
    right << "#{I18n.t('activerecord.pdfs.productions_list_pdf.from')}: #{@since_date}" if @since_date.present?
    right << "#{I18n.t('activerecord.pdfs.productions_list_pdf.to')}: #{@till_date}" if @till_date.present?
    right << "#{I18n.t('activerecord.pdfs.general.generated_at')}: #{@current_date}"

    table([
            [
              logo_cell,
              { content: title, inline_format: true, align: :center },
              { content: right.join("\n"), inline_format: true, align: :right }
            ]
          ], column_widths: [logo_width + 10, bounds.width * 0.4, bounds.width - logo_width - bounds.width * 0.4 - 10]) do
      cells.borders = []
      cells.padding = 4
      columns(0..2).valign = :middle
    end

    move_down 10
    stroke_horizontal_rule
    move_down 10
  end

  def machines_section
    return if @machines_with_allocations.blank?

    @machines_with_allocations.each do |area, machines|
      text "#{I18n.t('pdfs.operators.zone')}: #{area&.name}", size: 14, style: :bold
      move_down 10

      machines.each do |machine_data|
        text "#{I18n.t('pdfs.operators.machine')}: #{machine_data[:machine].name}", size: 12, style: :bold
        move_down 5

        if machine_data[:operator_allocations].any?
          table_data = [
            [
              I18n.t('activerecord.attributes.operation.operator_name'),
              I18n.t('activerecord.attributes.operation.present'),
              I18n.t('activerecord.attributes.operation.absent'),
              I18n.t('activerecord.attributes.operation.rate')
            ]
          ]

          machine_data[:operator_allocations].each do |operator, durations|
            total = durations[:total_duration].to_f
            absent = durations[:absent_duration].to_f
            present = total - absent
            percentage = total.positive? ? (present / total) * 100 : 0

            table_data << [
              operator.full_name,
              @view.float_to_duration(present),
              @view.float_to_duration(absent),
              number_to_percentage(percentage, precision: percentage.to_i == percentage ? 0 : 2)
            ]
          end

          table(table_data, header: true, row_colors: %w[F0F0F0 FFFFFF],
                            width: bounds.width,
                            column_widths: [bounds.width * 0.35, bounds.width * 0.2, bounds.width * 0.2, bounds.width * 0.25],
                            cell_style: { inline_format: true }) do
            row(0).font_style = :bold
            row(0).background_color = 'DDDDDD'
            cells.padding = 6
            cells.border_width = 0
          end
        else
          text I18n.t('bi.manufacturing.operator_allocations.index.no_data'), size: 10, align: :center, style: :italic
        end

        move_down 20
      end
    end
  end
end
