class MachinesPdf < Prawn::Document
  def initialize(options = {})
    super(page_size: 'A4', page_layout: :landscape, margin: [50, 50, 50, 70])
    @current_company = options[:current_company]
    @machines = options[:machines]
    @machines_products_quantity = options[:machines_products_quantity]
    @machines_products_duration = options[:machines_products_duration]
    @machines_products_labor_time = options[:machines_products_labor_time]
    @machine_downtimes = options[:machine_downtimes]
    @machines_productions_quantity_percentage = options[:machines_productions_quantity_percentage]
    @allocated_operators_duration = options[:allocated_operators_duration]
    @since_date = options[:since_date]
    @till_date = options[:till_date]
    @current_date = Time.zone.now.strftime('%F %R')

    @header_size = 18
    @text_size = 9
    @section_header_size = 12

    @chart_default_colors = %w[
      4285F4 EA4335 FBBC05 34A853 DA1884 00BCD4 FF9800 9C27B0 795548 607D8B
    ]

    font 'Helvetica'
    header
    summary_bar
    machines_section
    global_pie_chart
    footer
  end

  def header
    stroke_horizontal_rule
    move_down 6

    logo_path = Rails.root.join('app/assets/images/logo.png')
    logo_width = 70
    logo_height = 70
    logo_cell_content = if File.exist?(logo_path)
                          { image: logo_path, image_width: logo_width, image_height: logo_height }
                        else
                          { content: '<b>LOGO</b>', size: @text_size }
                        end

    title_cell_content = "<b>#{@current_company.name.to_s.upcase}</b>\n" \
                         "<font size='#{@header_size - 2}'><b>#{I18n.t('backend.breadcrumb.machines.index')}</b></font>"

    right_content = []
    right_content << "#{I18n.t('activerecord.pdfs.productions_list_pdf.from')}: #{@since_date}" if @since_date.present?
    right_content << "#{I18n.t('activerecord.pdfs.productions_list_pdf.to')}: #{@till_date}" if @till_date.present?
    right_content << "#{I18n.t('activerecord.pdfs.general.generated_at')}: #{@current_date}"

    table([
            [logo_cell_content, { content: title_cell_content, inline_format: true, align: :center },
             { content: right_content.join("\n"), inline_format: true, align: :right }]
          ], column_widths: [logo_width + 10, bounds.width * 0.4, bounds.width - logo_width - bounds.width * 0.4 - 10]) do
      cells.borders = []
      cells.padding = 4
      columns(0..2).valign = :middle
    end

    move_down 10
    stroke_horizontal_rule
    move_down 10
  end

  def summary_bar
    compliant_total = @machines_products_quantity.values.flat_map(&:values).compact.map(&:to_f).sum.round(0)
    duration_total = @machines_products_duration.values.flat_map(&:values).compact.map(&:to_f).sum.round(2)
    labor_time_total = @machines_products_labor_time.values.flat_map(&:values).compact.map(&:to_f).sum.round(2)
    downtime_total = @machine_downtimes.values.flat_map(&:values).compact.map(&:to_f).sum.round(2)
    allocated_total = @allocated_operators_duration.to_f.round(2)
    productivity_rate = labor_time_total.positive? ? (compliant_total.to_f / labor_time_total).round(2) : 0

    box_width = (bounds.width - 40) / 5
    box_height = 50
    y_start = cursor
    [[@current_company.quantity.presence || t('activerecord.attributes.production.quantity'), compliant_total],
     [I18n.t('activerecord.attributes.production.duration'), format_duration(duration_total)],
     [I18n.t('activerecord.attributes.production.productivity'), productivity_rate],
     ["#{I18n.t('activerecord.attributes.production.labor_time')} + #{I18n.t('activerecord.attributes.production.allocated_time')}", "#{format_duration(labor_time_total)} + #{format_duration(allocated_total)}"],
     [I18n.t('activerecord.pdfs.production_pdf.downtimes'), format_duration(downtime_total)]].each_with_index do |(label, value), i|
      bounding_box([i * (box_width + 10), y_start], width: box_width, height: box_height) do
        stroke_bounds
        pad(6) do
          text label, align: :center, size: @text_size
          move_down 5
          text value.to_s, align: :center, size: @text_size + 2, style: :bold
        end
      end
    end

    move_down box_height + 20
  end

  def machines_section
    @machines.each do |machine|
      start_new_page unless cursor == bounds.top
      move_down 10
      text machine.name, size: @header_size, style: :bold, align: :center

      machine_duration = @machines_products_duration[machine.name]&.values&.sum.to_f.round(2)
      machine_downtime = @machine_downtimes[machine.name]&.values&.sum.to_f.round(2)
      text "#{I18n.t('activerecord.models.downtime')} + #{I18n.t('activerecord.attributes.production.duration')}: #{format_duration(machine_downtime)} + #{format_duration(machine_duration)} = #{format_duration(machine_downtime + machine_duration)}",
           align: :center, size: @text_size, style: :italic

      move_down 5
      table_headers = [
        I18n.t('activerecord.attributes.production.product'),
        (@current_company.quantity.presence || t('activerecord.attributes.production.quantity')),
        I18n.t('activerecord.attributes.production.duration'),
        I18n.t('activerecord.attributes.production.labor_time')
      ]

      machine_quantities = @machines_products_quantity[machine.name] || {}
      machine_durations = @machines_products_duration[machine.name] || {}
      machine_labor_times = @machines_products_labor_time[machine.name] || {}

      table_data = [table_headers]

      machine_quantities.each do |product, quantity|
        duration = machine_durations[product].to_f
        labor_time = machine_labor_times[product].to_f
        table_data << [
          product,
          quantity.round(2),
          format_duration(duration),
          format_duration(labor_time)
        ]
      end

      table(table_data, header: true, width: bounds.width) do
        row(0).font_style = :bold
        row(0).background_color = 'EEEEEE'
        self.row_colors = %w[FFFFFF F9F9F9]
        self.cell_style = { size: @text_size, padding: 5 }
        columns(1..3).align = :right
      end

      move_down 10
      machine_downtime_table(machine)
      move_down 20
    end
  end

  def machine_downtime_table(machine)
    data = @machine_downtimes[machine.name]
    return if data.blank?

    text I18n.t('activerecord.models.downtime'), style: :bold, size: @text_size + 1
    table_data = [[I18n.t('activerecord.attributes.downtime.reason'), I18n.t('activerecord.attributes.downtime.duration')]]
    data.each do |reason, hours|
      table_data << [reason.to_s, format_duration(hours)]
    end

    table(table_data, header: true, width: bounds.width) do
      row(0).font_style = :bold
      row(0).background_color = 'EEEEEE'
      self.row_colors = %w[FFFFFF F9F9F9]
      self.cell_style = { size: @text_size, padding: 5 }
      columns(1).align = :right
    end
  end

  def global_pie_chart
    start_new_page
    move_down 30
    text 'Compliant items produced per machine/line', size: @section_header_size, align: :center
    move_down 10

    if @machines_productions_quantity_percentage.present?
      draw_pie_chart_and_legend(@machines_productions_quantity_percentage)
    else
      text I18n.t('activerecord.pdfs.finished_products_pdf.no_chart_data'), align: :center, size: @text_size, style: :italic
    end
  end

  def footer
    number_pages '<page> / <total>', align: :right, size: @text_size, start_count_at: 1
  end

  private

  def format_duration(hours)
    return '0h' if hours.nil? || hours.zero?

    minutes = (hours * 60).to_i
    h = minutes / 60
    m = minutes % 60
    h.positive? ? "#{h}h #{m}m" : "#{m}m"
  end

  def draw_pie_chart_and_legend(chart_data_input)
    chart_data = chart_data_input.to_h.transform_keys(&:to_s)
    return if chart_data.blank?

    total = chart_data.values.map(&:to_f).sum
    return if total.zero?

    radius = 80
    center_x = bounds.width / 2
    center_y = cursor - radius - 10
    current_angle = 0
    color_index = 0

    chart_data.each do |_label, value|
      slice_angle = (value.to_f / total) * 360
      fill_color @chart_default_colors[color_index % @chart_default_colors.size]
      fill_pie(center_x, center_y, radius, current_angle, current_angle + slice_angle)
      current_angle += slice_angle
      color_index += 1
    end

    move_cursor_to center_y - radius - 10
    color_index = 0
    chart_data.each_slice(4) do |items|
      row = items.map do |label, value|
        color = @chart_default_colors[color_index % @chart_default_colors.size]
        percent = ((value.to_f / total) * 100).round(1)
        color_index += 1
        "<color rgb='#{color}'>*</color> #{label} (#{percent}%)"
      end
      text row.join('     '), size: @text_size, inline_format: true
      move_down 5
    end
  end

  def fill_pie(center_x, center_y, radius, angle_start, angle_end)
    angle_start_rad = (90 - angle_start) * Math::PI / 180
    move_to [center_x, center_y]
    line_to [center_x + radius * Math.cos(angle_start_rad), center_y + radius * Math.sin(angle_start_rad)]
    (angle_start..angle_end).step(2).each do |angle|
      angle_rad = (90 - angle) * Math::PI / 180
      line_to [center_x + radius * Math.cos(angle_rad), center_y + radius * Math.sin(angle_rad)]
    end
    line_to [center_x, center_y]
    fill
  end
end
