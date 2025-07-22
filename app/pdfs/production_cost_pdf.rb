class ProductionCostPdf < Prawn::Document
  def initialize(workorders, unit_costs_by_product, since_date, till_date, grouping, default_currency)
    super(page_size: 'A4', page_layout: :landscape, margin: [50, 50, 50, 70])
    @current_company = Company.find_by(subdomain: Apartment::Tenant.current)
    @workorders = workorders
    @unit_costs_by_product = unit_costs_by_product
    @since_date = since_date
    @till_date = till_date
    @current_date = Time.zone.now.strftime('%F %R')
    @grouping = grouping
    @default_currency = default_currency

    @header_size = 18
    @text_size = 9
    @caption_size = 10
    @section_header_size = 12
    @chart_title_size = 10

    @chart_default_colors = %w[
      #4285F4 #EA4335 #FBBC05 #34A853 #DA1884 #00BCD4 #FF9800 #9C27B0 #795548 #607D8B
      #2196F3 #F44336 #FFEB3B #8BC34A #E91E63 #009688 #FFC107 #673AB7 #CDDC39 #FF5722
    ].map { |c| c.delete('#') }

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
                        "<font size='#{@header_size - 2}'><b>#{I18n.t('activerecord.pdfs.production_cost_pdf.title')}</b></font>"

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
    draw_total_summary_section

    text "<b>#{I18n.t('activerecord.pdfs.production_cost_pdf.workorders_cost')}</b>",
         size: @section_header_size, inline_format: true, style: :bold
    move_down 10

    if @workorders.any?
      table_headers = [
        I18n.t('activerecord.attributes.workorder.name'),
        I18n.t('activerecord.attributes.workorder.quantity'),
        I18n.t('activerecord.attributes.workorder.cost'),
        I18n.t('activerecord.attributes.workorder.due_date')
      ]

      table_data = [table_headers] + @workorders.sort_by(&:duedate).map do |workorder|
        [
          workorder.product&.name || '-',
          formatted_number(workorder.quantity),
          format_currency(workorder.cost),
          workorder.duedate.to_s(:long)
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

        columns([0, 3]).align = :left
        columns([1, 2]).align = :right
      end
    else
      text I18n.t('activerecord.pdfs.production_cost_pdf.no_data'), align: :center, size: @text_size, style: :italic
    end
    move_down 30

    chart_title = I18n.t('activerecord.pdfs.production_cost_pdf.products_costs_report') + " per #{@grouping.capitalize}"

    estimated_chart_section_height = 250 + 40 + 15 + 60
    if cursor < estimated_chart_section_height
      start_new_page
    end

    if @unit_costs_by_product.any?
      draw_line_chart(@unit_costs_by_product, chart_title)
    else
      text I18n.t('activerecord.pdfs.production_cost_pdf.no_chart_data'), align: :center, size: @text_size
    end
    move_down 30
  end

  def footer
    stroke_horizontal_rule
    move_down 10
    text "Page #{page_number} of #{page_count}", size: @caption_size, align: :right
  end

  private

  def format_currency(value)
    return 'N/A' if value.nil?

    "#{value.round(3)} #{@default_currency}"
  end

  def formatted_number(value)
    value.round(0).to_s
  end

  def format_duration_h_m(seconds)
    return '0s' if seconds.nil? || seconds.zero?

    minutes = (seconds / 60).to_i
    hours = minutes / 60
    remaining_minutes = minutes % 60
    if hours.positive? && remaining_minutes.positive?
      "#{hours}h #{remaining_minutes}m"
    elsif hours.positive?
      "#{hours}h"
    else
      "#{remaining_minutes}m"
    end
  end

  def draw_total_summary_section
    total_cost = @workorders.sum(:cost)&.round(3) || 0
    total_workorders_count = @workorders&.count || 0

    box_width = (bounds.width - 20) / 2
    box_height = 60

    y_start = cursor

    bounding_box([0, y_start], width: box_width, height: box_height) do
      stroke_bounds
      pad(8) do
        text '<b>Total</b>', inline_format: true, align: :center, size: @text_size
        move_down 5
        text I18n.t('activerecord.attributes.workorder.total.cost'), align: :center, size: @text_size
        move_down 5
        text format_currency(total_cost), align: :center, size: @text_size + 1, style: :bold
      end
    end

    bounding_box([box_width + 20, y_start], width: box_width, height: box_height) do
      stroke_bounds
      pad(8) do
        text '<b>Total</b>', inline_format: true, align: :center, size: @text_size
        move_down 5
        text I18n.t('activerecord.attributes.workorders.count'), align: :center, size: @text_size
        move_down 5
        text total_workorders_count.to_s, align: :center, size: @text_size + 1, style: :bold
      end
    end

    move_down box_height + 10
  end

  def draw_line_chart(chart_data_by_product, chart_title, chart_height = 250)
    all_time_points = chart_data_by_product.values.flat_map(&:keys).uniq.sort

    return if all_time_points.empty?

    x_axis_label_height = 40
    y_axis_label_width = 40

    chart_area_width = bounds.width - y_axis_label_width
    effective_chart_height = chart_height

    x_coords = {}
    x_step = all_time_points.size > 1 ? chart_area_width.to_f / (all_time_points.size - 1) : 0
    all_time_points.each_with_index do |time_point, i|
      x_coords[time_point] = i * x_step
    end

    all_unit_costs = chart_data_by_product.values.flat_map(&:values).compact
    min_cost = all_unit_costs.min || 0
    max_cost = all_unit_costs.max || 0

    max_cost_buffered = max_cost.positive? ? max_cost * 1.1 : 1.0

    min_cost = [min_cost, 0].max

    cost_range = max_cost_buffered - min_cost
    y_scale = cost_range.positive? ? effective_chart_height.to_f / cost_range : 0

    estimated_legend_items_count = chart_data_by_product.keys.size
    legend_items_per_row = 4
    box_size = 10
    spacing = 10
    estimated_legend_rows = (estimated_legend_items_count.to_f / legend_items_per_row).ceil
    estimated_legend_height = (estimated_legend_rows * (box_size + 8)) + 30

    title_height_estimate = 25
    total_content_height = title_height_estimate + effective_chart_height + x_axis_label_height + 15 + estimated_legend_height + 20

    legend_items = []

    bounding_box([bounds.left, cursor], width: bounds.width, height: total_content_height) do
      text "<b>#{chart_title}</b>", size: @chart_title_size, inline_format: true, align: :center
      move_down 10

      bounding_box([bounds.left, cursor], width: bounds.width, height: effective_chart_height + x_axis_label_height + 15) do
        translate(y_axis_label_width, x_axis_label_height) do
          stroke_color 'AAAAAA'
          line_width 0.5
          stroke_line [0, 0], [0, effective_chart_height]

          stroke_line [0, 0], [chart_area_width, 0]

          num_y_labels = 5
          (0...num_y_labels).each do |i|
            y_pos = (effective_chart_height.to_f / (num_y_labels - 1)) * i
            value_at_y = min_cost + (cost_range / (num_y_labels - 1)) * i
            text_box format_currency(value_at_y),
                     at: [-y_axis_label_width + 5, y_pos - @text_size / 2],
                     width: y_axis_label_width - 10,
                     size: @text_size - 2,
                     align: :right
            stroke_line [-3, y_pos], [0, y_pos]
          end
          text_box I18n.t('activerecord.pdfs.production_cost_pdf.product_cost'),
                   at: [-y_axis_label_width, effective_chart_height / 2 + 15],
                   width: y_axis_label_width,
                   size: @text_size,
                   rotate: 90,
                   align: :center

          label_max_width = 80
          label_min_width = 30
          label_angle = 45

          all_time_points.each_with_index do |time_point, i|
            x_pos = x_coords[time_point]

            stroke_line [x_pos, -3], [x_pos, 0]

            label_text = case @grouping
                         when 'day' then time_point.strftime('%d %b')
                         when 'week' then "W#{time_point.strftime('%W')}"
                         when 'month' then time_point.strftime('%b %Y')
                         else time_point.to_s
                         end

            next if all_time_points.size > 12 && i.odd?

            label_box_width = x_step.positive? ? [x_step * 0.9, label_max_width].min : label_max_width
            label_box_width = [label_box_width, label_min_width].max

            rotate(label_angle, origin: [x_pos, -x_axis_label_height + 5]) do
              text_box label_text,
                       at: [x_pos, -x_axis_label_height + 5],
                       width: label_box_width,
                       height: 20,
                       size: @text_size - 2,
                       align: :left,
                       overflow: :shrink_to_fit
            end
          end

          text_box I18n.t('activerecord.pdfs.production_cost_pdf.period'),
                   at: [chart_area_width / 2, -x_axis_label_height - 25],
                   width: chart_area_width,
                   size: @text_size,
                   align: :center

          color_index = 0

          chart_data_by_product.each do |product, data|
            product_name = product.name
            prawn_color = @chart_default_colors[color_index % @chart_default_colors.length]
            fill_color prawn_color
            stroke_color prawn_color
            line_width 1

            points = []
            data.sort.each do |time_point, unit_cost|
              x = x_coords[time_point]
              y = (unit_cost - min_cost) * y_scale
              points << [x, y]
            end

            if points.size > 1
              points.each_cons(2) do |(x1, y1), (x2, y2)|
                stroke_line [x1, y1], [x2, y2]
              end
            end

            points.each do |x, y|
              fill_circle [x, y], 2
            end

            legend_items << { name: product_name, color: prawn_color }
            color_index += 1
          end
        end
      end

      move_down 10

      text "<b>#{I18n.t('activerecord.pdfs.general.legend')}</b>", size: @caption_size, inline_format: true, align: :center
      move_down 5

      legend_items_per_row = 4
      box_size = 10
      spacing = 10
      item_width = (bounds.width - (legend_items_per_row - 1) * spacing) / legend_items_per_row

      legend_items.each_slice(legend_items_per_row).with_index do |items, _row_index|
        y_position = cursor
        items.each_with_index do |item, col_index|
          x_position = bounds.left + col_index * (item_width + spacing)

          bounding_box([x_position, y_position], width: item_width, height: box_size + 4) do
            fill_color item[:color]
            fill_rectangle [0, box_size], box_size, box_size
            stroke_rectangle [0, box_size], box_size, box_size
            fill_color '000000'
            text_box item[:name],
                     at: [box_size + 5, box_size],
                     width: item_width - box_size - 5,
                     height: box_size,
                     size: @text_size,
                     valign: :center,
                     overflow: :shrink_to_fit
          end
        end
        move_down box_size + 8
      end
    end
    move_down 10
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
