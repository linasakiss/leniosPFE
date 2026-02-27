class ProductionsListPdf < Prawn::Document
  def initialize(current_company, productions, since_date, till_date)
    super(page_size: 'A4', page_layout: :landscape, margin: [50, 50, 50, 70])
    @current_company = current_company
    @productions = productions
    @since_date = since_date
    @till_date = till_date
    @current_date = Time.zone.now.strftime('%F %R')
    @header_size = 18
    @text_size = 9
    @caption_size = 10
    header
    body
    footer
  end

  def header
    stroke_horizontal_rule
    move_down 5

    logo_path = Rails.root.join('app/assets/images/logo.png')
    logo_width = 70
    logo_height = 70
    logo_cell_content = if File.exist?(logo_path)
                          { image: logo_path, image_width: logo_width, image_height: logo_height }
                        else
                          { content: '<b>LOGO MISSING</b>', size: @caption_size, inline_format: true }
                        end

    title_cell_content = "<b>#{@current_company.name.to_s.upcase}</b>\n" \
                        "<font size='#{@header_size - 2}'><b>#{I18n.t('activerecord.pdfs.productions_list_pdf.title')}</b></font>"

    right_content = []
    if @since_date.present? && @till_date.present?
      right_content << "#{I18n.t('activerecord.pdfs.productions_list_pdf.from')}: #{@since_date}"
      right_content << "#{I18n.t('activerecord.pdfs.productions_list_pdf.to')}: #{@till_date}"
    elsif @since_date.present?
      right_content << "#{I18n.t('activerecord.pdfs.productions_list_pdf.from')}: #{@since_date}"
      right_content << "#{I18n.t('activerecord.pdfs.productions_list_pdf.to')}: #{@current_date}"
    elsif @till_date.present?
      right_content << "#{I18n.t('activerecord.pdfs.productions_list_pdf.to')}: #{@till_date}"
    else
      right_content << I18n.t('activerecord.pdfs.productions_list_pdf.all_dates')
    end
    right_content << "#{I18n.t('activerecord.pdfs.general.generated_at')}: #{@current_date}"

    table_data = [
      [
        logo_cell_content,
        { content: title_cell_content, inline_format: true, align: :center },
        { content: right_content.join("\n"), inline_format: true, align: :right }
      ]
    ]

    total_width = bounds.width
    logo_col_width = logo_width + 10
    title_col_width = total_width * 0.4
    right_col_width = total_width - logo_col_width - title_col_width

    table(table_data, column_widths: [logo_col_width, title_col_width, right_col_width]) do
      cells.borders = []
      cells.padding = 2

      column(0).valign = :middle
      column(1).valign = :middle
      column(2).valign = :middle
    end

    move_down 5
    stroke_horizontal_rule
    move_down 10
  end

  def body
    table_headers = [
      [@current_company.batch_number.presence || I18n.t('activerecord.pdfs.production_pdf.batch_number')],
      I18n.t('activerecord.pdfs.production_pdf.product_name'),
      I18n.t('activerecord.pdfs.production_pdf.start_date'),
      I18n.t('activerecord.pdfs.production_pdf.end_date'),
      @current_company.quantity.presence || I18n.t('activerecord.pdfs.production_pdf.quantity'),
      I18n.t('activerecord.pdfs.production_pdf.commande'),
      I18n.t('activerecord.pdfs.production_pdf.machine_name'),
      I18n.t('activerecord.pdfs.productions_list_pdf.raw_materials')
    ]

    table_data = [table_headers] + @productions.map do |production|
      [
        production.batch_number || '-',
        production.type == 'global' ? production.type.upcase : (production.product&.name || production.operation&.product&.name || '-'),
        (I18n.l(production.started_at, format: :short) rescue '-'),
        production.translated_date || '-',
        (production.quantity || 0).to_f.round(2),
        production&.order&.customized_number || production&.workorder&.order&.customized_number || '-',
        production&.machine.try(:name) || '-',
        raw_materials_table_content(production)
      ]
    end

    total_page_width = bounds.width

    column_widths = {
      0 => 65,  # Batch Number
      1 => 100, # Product/Operation Name
      2 => 65,  # Started At
      3 => 65,  # Translated Date
      4 => 65,  # Quantity
      5 => 80,  # Commande
      6 => 70,  # Machine Name
      7 => total_page_width - (65 + 100 + 65 + 65 + 65 + 80 + 70) # Raw Materials (fills remaining space)
    }

    table(table_data, header: true) do
      row(0).font_style = :bold
      row(0).background_color = 'DDDDDD'
      row(0).align = :center
      row(0).valign = :middle

      self.row_colors = %w[FFFFFF F9F9F9]
      self.column_widths = column_widths
      self.cell_style = {
        borders: [:bottom],
        border_width: 0.5,
        border_color: 'CCCCCC',
        padding: [5, 5, 5, 5],
        size: @text_size,
        font: 'Helvetica'
      }

      columns([0, 1, 5, 6, 7]).align = :left # Batch, Product, Commande, Machine, Raw Materials
      columns([2, 3]).align = :center        # Started At, Translated Date
      columns([4]).align = :right           # Quantity
    end
  end

  def raw_materials_table_content(production)
    if production.consumed_articles.any?
      consumed_articles_data = [
        [
          "<b>#{I18n.t('activerecord.attributes.consumed_article.product')}</b>",
          "<b>#{I18n.t('activerecord.attributes.consumed_article.quantity')}</b>"
        ]
      ] + production.consumed_articles.includes(:product).map do |ca|
        [
          ca.product&.name || '-',
          (ca.quantity || 0).to_f.round(5)
        ]
      end

      make_table(consumed_articles_data, cell_style: { size: @text_size - 1, borders: [], padding: 2, inline_format: true }) do
        row(0).font_style = :bold
        row(0).background_color = 'EEEEEE'
        row(0).align = :center
        columns([0]).align = :left
        columns([1]).align = :right
      end
    else
      I18n.t('activerecord.pdfs.productions_list_pdf.nothing_consumed')
    end
  end

  def footer
    stroke_horizontal_rule
    move_down 10
    text "Page #{page_number} of #{page_count}", size: @caption_size, align: :right
  end
end
