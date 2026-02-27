class SemiFinishedPdf < Prawn::Document
  def initialize(product_quantities, product_durations, product_quantities_percentage, since_date, till_date)
    super(page_size: 'A4', page_layout: :landscape, margin: [50, 50, 50, 70])
    @current_company = Company.find_by(subdomain: Apartment::Tenant.current)
    @product_quantities = product_quantities # Hash: [[product_name, reference], quantity]
    @product_durations = product_durations   # Hash: product_name => duration
    @product_quantities_percentage = product_quantities_percentage.is_a?(Array) ? product_quantities_percentage.to_h : product_quantities_percentage
    @since_date = since_date
    @till_date = till_date
    @current_date = Time.zone.now.strftime('%F %R')
    @header_size = 18
    @text_size = 9
    @caption_size = 10
    @category_header_size = 12
    @chart_default_colors = %w[
      #4285F4 #EA4335 #FBBC05 #34A853 #DA1884 #00BCD4 #FF9800 #9C27B0 #795548 #607D8B
      #2196F3 #F44336 #FFEB3B #8BC34A #E91E63 #009688 #FFC107 #673AB7 #CDDC39 #FF5722
    ].map { |c| c.delete('#') }

    header
    body
    add_chart_section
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
                        "<font size='#{@header_size - 2}'><b>#{I18n.t('activerecord.pdfs.semi_finished_pdf.title', default: 'Semi-Finished Products Report')}</b></font>"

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
    text "<b>#{I18n.t('activerecord.pdfs.semi_finished_pdf.products_table_title', default: 'Semi-Finished Products')}</b>", size: @category_header_size, inline_format: true
    move_down 5

    if @product_quantities.present? && @product_quantities.any?
      table_headers = [
        I18n.t('activerecord.attributes.production.product'),
        I18n.t('activerecord.attributes.production.reference', default: 'Reference'),
        (@current_company.quantity.presence || t('activerecord.attributes.production.quantity')),
        I18n.t('activerecord.attributes.production.duration'),
        I18n.t('activerecord.attributes.production.capacity', default: 'Capacity')
      ]

      table_data = [table_headers]
      total_quantity = 0.0
      total_duration = 0.0

      @product_quantities.sort.each do |(product_name, reference), quantity|
        duration = @product_durations[product_name] || 0
        capacity = duration.nil? || duration.zero? ? 0 : (quantity / duration).round
        table_data << [
          product_name,
          reference || 'N/A',
          quantity.round(3),
          duration.round(2),
          capacity
        ]
        total_quantity += quantity
        total_duration += duration
      end

      table_data << [
        "<b>#{I18n.t('activerecord.pdfs.general.total')}</b>",
        '',
        "<b>#{total_quantity.round(3)}</b>",
        "<b>#{total_duration.round(2)}</b>",
        ''
      ]

      table(table_data, header: true, width: bounds.width) do
        row(0).font_style = :bold
        row(0).background_color = 'DDDDDD'
        row(0).align = :center
        row(0).valign = :middle
        row(-1).font_style = :bold
        row(-1).background_color = 'F0F0F0'
        self.row_colors = %w[FFFFFF F9F9F9]
        self.cell_style = {
          borders: [:bottom],
          border_width: 0.5,
          border_color: 'CCCCCC',
          padding: [5, 5, 5, 5],
          size: @text_size,
          font: 'Helvetica',
          inline_format: true
        }
        columns([0, 1]).align = :left
        columns([2, 3, 4]).align = :right
      end
    else
      text I18n.t('activerecord.pdfs.semi_finished_pdf.no_products', default: 'No semi-finished products found.'), size: @text_size, style: :italic
    end
    move_down 20
  end

  def add_chart_section
    start_new_page
    move_down 30
    text "<b>#{I18n.t('activerecord.pdfs.semi_finished_pdf.products_quantities_percentage', default: 'Products Quantities Percentage')}</b>",
         size: @category_header_size, inline_format: true, align: :center
    move_down 20

    chart_data = @product_quantities_percentage
    total_sum = chart_data.values.sum.to_f

    if total_sum.zero?
      text I18n.t('activerecord.pdfs.semi_finished_pdf.no_chart_data', default: 'No chart data'), align: :center, size: @text_size
      return
    end

    chart_radius = 100
    chart_center_x = bounds.width / 2
    chart_center_y = cursor - chart_radius - 10

    current_angle = 0
    color_index = 0
    chart_data.each do |_product_name, value|
      percentage = (value.to_f / total_sum) * 100
      slice_angle = (percentage / 100) * 360
      prawn_color = @chart_default_colors[color_index % @chart_default_colors.length]
      fill_color prawn_color
      fill_pie(chart_center_x, chart_center_y, chart_radius, current_angle, current_angle + slice_angle)
      current_angle += slice_angle
      color_index += 1
    end

    move_cursor_to chart_center_y - chart_radius - 20
    legend_x = chart_center_x - chart_radius
    text "<b>#{I18n.t('activerecord.pdfs.semi_finished_pdf.legend', default: 'Legend')}</b>", size: @caption_size, inline_format: true, align: :center
    move_down 5
    color_index = 0
    chart_data.each do |product_name, value|
      percentage = (value.to_f / total_sum) * 100
      prawn_color = @chart_default_colors[color_index % @chart_default_colors.length]
      fill_color prawn_color
      box_y = cursor
      box_size = 10
      fill_rectangle [legend_x, box_y], box_size, box_size
      stroke_rectangle [legend_x, box_y], box_size, box_size
      text_box "#{product_name} (#{percentage.round(2)}%)",
               at: [legend_x + box_size + 5, box_y],
               width: 300,
               height: box_size,
               size: @text_size,
               valign: :center
      move_down box_size + 4
      color_index += 1
    end
  end

  def footer
    stroke_horizontal_rule
    move_down 10
    text "Page #{page_number} of #{page_count}", size: @caption_size, align: :right
  end

  private

  def fill_pie(center_x, center_y, radius, start_angle_clockwise, end_angle_clockwise)
    prawn_start_angle_deg = (90 - end_angle_clockwise) % 360
    prawn_end_angle_deg = (90 - start_angle_clockwise) % 360
    prawn_start_angle_deg = prawn_start_angle_deg.negative? ? prawn_start_angle_deg + 360 : prawn_start_angle_deg
    prawn_end_angle_deg = prawn_end_angle_deg.negative? ? prawn_end_angle_deg + 360 : prawn_end_angle_deg
    angle_span = (prawn_end_angle_deg - prawn_start_angle_deg + 360) % 360
    angle_span = 360 if angle_span.zero? && (end_angle_clockwise - start_angle_clockwise).abs >= 360
    segments = (angle_span / 360.0 * 60).to_i
    segments = 2 if segments < 2
    save_graphics_state do
      fill do
        move_to [center_x, center_y]
        start_angle_rad = prawn_start_angle_deg * Math::PI / 180
        x_start = center_x + radius * Math.cos(start_angle_rad)
        y_start = center_y + radius * Math.sin(start_angle_rad)
        line_to [x_start, y_start]
        (1..segments).each do |i|
          current_segment_angle_deg = prawn_start_angle_deg + (angle_span * i / segments.to_f)
          current_segment_angle_rad = current_segment_angle_deg * Math::PI / 180
          x_segment = center_x + radius * Math.cos(current_segment_angle_rad)
          y_segment = center_y + radius * Math.sin(current_segment_angle_rad)
          line_to [x_segment, y_segment]
        end
        line_to [center_x, center_y]
      end
    end
  end
end
