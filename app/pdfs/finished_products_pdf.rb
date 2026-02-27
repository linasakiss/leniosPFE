class FinishedProductsPdf < Prawn::Document
  def initialize(current_company, product_quantities, product_durations, product_quantities_percentage, since_date, till_date)
    super(page_size: 'A4', page_layout: :landscape, margin: [50, 50, 50, 70])
    @current_company = current_company
    @product_quantities = product_quantities
    @product_durations = product_durations
    @product_quantities_percentage = product_quantities_percentage
    @since_date = since_date
    @till_date = till_date
    @current_date = Time.zone.now.strftime('%F %R')
    @header_size = 18
    @text_size = 9
    @caption_size = 10
    @section_header_size = 12

    @chart_default_colors = %w[
      #4285F4 #EA4335 #FBBC05 #34A853 #DA1884 #00BCD4 #FF9800 #9C27B0 #795548 #607D8B
      #2196F3 #F44336 #FFEB3B #8BC34A #E91E63 #009688 #FFC107 #673AB7 #CDDC39 #FF5722
    ].map { |c| c.delete('#') }

    header
    body
    add_quantity_chart_section
    add_duration_chart_section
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
                        "<font size='#{@header_size - 2}'><b>#{I18n.t('activerecord.pdfs.finished_products_pdf.title')}</b></font>"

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
    grouped_quantities = @product_quantities.to_h.each_with_object(Hash.new(0)) do |((name, _ref), qty), acc|
      acc[name] += qty.to_f
    end

    total_quantity = grouped_quantities.values.sum.round(0)
    total_duration_hours = @product_durations.to_h.values.compact.map(&:to_f).sum
    total_duration = format_duration(total_duration_hours)

    box_width = (bounds.width - 20) / 2
    box_height = 60

    y_start = cursor

    bounding_box([0, y_start], width: box_width, height: box_height) do
      stroke_bounds
      pad(8) do
        text '<b>Total</b>', inline_format: true, align: :center, size: @text_size
        move_down 5
        text (@current_company.quantity.presence || I18n.t('activerecord.attributes.production.quantity')), align: :center, size: @text_size
        move_down 5
        text total_quantity.to_s, align: :center, size: @text_size + 1, style: :bold
      end
    end

    bounding_box([box_width + 20, y_start], width: box_width, height: box_height) do
      stroke_bounds
      pad(8) do
        text '<b>Total</b>', inline_format: true, align: :center, size: @text_size
        move_down 5
        text I18n.t('activerecord.attributes.production.duration'), align: :center, size: @text_size
        move_down 5
        text total_duration, align: :center, size: @text_size + 1, style: :bold
      end
    end

    move_down box_height

    text "<b>#{I18n.t('activerecord.pdfs.finished_products_pdf.produced_products')}</b>",
         size: @section_header_size, inline_format: true, style: :bold
    move_down 10

    if @product_quantities.any?
      table_headers = [
        I18n.t('activerecord.attributes.production.product'),
        (@current_company.quantity.presence || I18n.t('activerecord.attributes.production.quantity')),
        I18n.t('activerecord.attributes.production.duration'),
        I18n.t('activerecord.attributes.production.capacity')
      ]

      table_data = [table_headers] + @product_quantities.sort.map do |(product_name, product_reference), quantity|
        product_full_name = "#{product_name}\n<font size='#{@text_size - 2}'><i>#{product_reference || 'N/A'}</i></font>"
        duration = @product_durations[product_name] || 0
        capacity = duration.nil? || duration.zero? ? 0 : (quantity.to_f / duration).round(2)

        [
          product_full_name,
          quantity.round(3),
          format_duration(duration),
          capacity
        ]
      end

      table(table_data, header: true, width: bounds.width) do
        row(0).font_style = :bold
        row(0).background_color = 'DDDDDD'
        row(0).align = :center
        row(0).valign = :middle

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

        columns([0]).align = :left
        columns([1, 2, 3]).align = :right
      end
    else
      text I18n.t('activerecord.pdfs.finished_products_pdf.no_data'), align: :center, size: @text_size, style: :italic
    end
    move_down 30
  end

  def add_quantity_chart_section
    start_new_page

    move_down 30
    text "<b>#{I18n.t('activerecord.pdfs.finished_products_pdf.article_quantities_percentage')}</b>",
         size: @section_header_size, inline_format: true, align: :center
    move_down 20

    chart_data = @product_quantities_percentage

    if chart_data.empty?
      text I18n.t('activerecord.pdfs.finished_products_pdf.no_chart_data'), align: :center, size: @text_size
      return
    end

    draw_pie_chart_and_legend(chart_data)
  end

  def add_duration_chart_section
    start_new_page

    move_down 30
    text "<b>#{I18n.t('activerecord.pdfs.finished_products_pdf.article_durations')}</b>",
         size: @section_header_size, inline_format: true, align: :center
    move_down 20

    chart_data = @product_durations

    if chart_data.empty?
      text I18n.t('activerecord.pdfs.finished_products_pdf.no_chart_data'), align: :center, size: @text_size
      return
    end

    draw_pie_chart_and_legend(chart_data, true)
  end

  def footer
    stroke_horizontal_rule
    move_down 10
    text "Page #{page_number} of #{page_count}", size: @caption_size, align: :right
  end

  private

  def format_duration(hours)
    return '0h' if hours.nil? || hours.zero?

    total_minutes = (hours * 60).to_i
    formatted_hours = total_minutes / 60
    remaining_minutes = total_minutes % 60
    if formatted_hours.positive? && remaining_minutes.positive?
      "#{formatted_hours}h #{remaining_minutes}m"
    elsif formatted_hours.positive?
      "#{formatted_hours}h"
    else
      "#{remaining_minutes}m"
    end
  end

  def draw_pie_chart_and_legend(chart_data_input, is_duration_chart = false)
    processed_chart_data = {}
    if chart_data_input.is_a?(Array)
      chart_data_input.each do |item|
        next unless item.is_a?(Array) && item.size == 2

        key = item[0]
        value = item[1]
        string_key = key.is_a?(Array) ? key.join(' - ') : key.to_s
        processed_chart_data[string_key] = value
      end
    elsif chart_data_input.is_a?(Hash)
      chart_data_input.each do |key, value|
        string_key = key.is_a?(Array) ? key.join(' - ') : key.to_s
        processed_chart_data[string_key] = value
      end
    else
      return
    end

    chart_data = processed_chart_data

    chart_radius = 100
    chart_center_x = bounds.width / 2
    chart_center_y = cursor - chart_radius - 10

    total_sum = chart_data.values.sum.to_f

    if total_sum.zero?
      text I18n.t('activerecord.pdfs.finished_products_pdf.no_chart_data'), align: :center, size: @text_size
      return
    end

    current_angle = 0
    color_index = 0
    chart_data.each do |_product_name_string, value|
      percentage = (value.to_f / total_sum) * 100
      slice_angle = (percentage / 100) * 360
      prawn_color = @chart_default_colors[color_index % @chart_default_colors.length]
      fill_color prawn_color
      fill_pie(chart_center_x, chart_center_y, chart_radius, current_angle, current_angle + slice_angle)
      current_angle += slice_angle
      color_index += 1
    end

    move_cursor_to chart_center_y - chart_radius - 20
    text "<b>#{I18n.t('activerecord.pdfs.general.legend')}</b>", size: @caption_size, inline_format: true, align: :center
    move_down 10

    legend_items_per_row = 4
    box_size = 10
    spacing = 10
    item_width = (bounds.width - (legend_items_per_row - 1) * spacing) / legend_items_per_row

    color_index = 0
    chart_data.each_slice(legend_items_per_row).with_index do |items, _row_index|
      y_position = cursor
      items.each_with_index do |(product_name_string, value), col_index|
        x_position = bounds.left + col_index * (item_width + spacing)
        display_value = if is_duration_chart
                          format_duration(value.round(2))
                        else
                          "#{((value.to_f / total_sum) * 100).round(2)}%"
                        end
        prawn_color = @chart_default_colors[color_index % @chart_default_colors.length]

        bounding_box([x_position, y_position], width: item_width, height: box_size + 4) do
          fill_color prawn_color
          fill_rectangle [0, box_size], box_size, box_size
          stroke_rectangle [0, box_size], box_size, box_size
          fill_color '000000'
          text_box "#{product_name_string} (#{display_value})",
                   at: [box_size + 5, box_size],
                   width: item_width - box_size - 5,
                   height: box_size,
                   size: @text_size,
                   valign: :center,
                   overflow: :shrink_to_fit
        end
        color_index += 1
      end
      move_down box_size + 8
    end
  end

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
