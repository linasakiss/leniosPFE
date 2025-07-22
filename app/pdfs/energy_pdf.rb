class EnergyPdf < Prawn::Document
  def initialize(current_company, energy_data, since_date, till_date)
    super(page_size: 'A4', page_layout: :landscape, margin: [50, 50, 50, 70])
    @current_company = current_company
    @energy_data = energy_data
    @since_date = since_date
    @till_date = till_date
    @current_date = Time.zone.now.strftime('%F %R')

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
                        "<font size='#{@header_size - 2}'><b>#{I18n.t('activerecord.pdfs.energy_pdf.title')}</b></font>"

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
    # General Counter Energy Section
    draw_general_counter_energy_section(@energy_data[:general_counter])

    # Ratio Daily Consumed Electricity Section
    draw_ratio_daily_consumed_electricity_section(@energy_data[:ratio_daily_consumed_electricity])

    # Individual Sensor Energy Sections
    @energy_data[:sensor_energies].each_with_index do |sensor_data, index|
      if index.positive? && cursor < 150
        start_new_page
      end
      draw_sensor_energy_section(sensor_data)
    end
  end

  def footer
    stroke_horizontal_rule
    move_down 10
    text "Page #{page_number} of #{page_count}", size: @caption_size, align: :right
  end

  private

  def formatted_number(value)
    value.round(0).to_s
  end

  def format_energy_value(value, unit = 'kWh')
    "#{value.round(3)} #{unit}"
  end

  def draw_general_counter_energy_section(data)
    return unless data && data[:general_counter_consumed_electricity].present?

    text "<b>#{I18n.t('activerecord.pdfs.energy_pdf.general_counter_energy_title')}</b>",
         size: @section_header_size, inline_format: true, align: :center
    move_down 10

    total_consumed = data[:general_counter_consumed_electricity]
    sum_quantity = data[:sum_quantity]
    average_consumed = data[:average_consumed_electricity]
    reference_unit = data[:reference]

    panel_width = bounds.width / 3.0
    panel_height = 60
    y_start = cursor

    # Total Consumed Electricity
    bounding_box([0, y_start], width: panel_width, height: panel_height) do
      stroke_bounds
      pad(5) do
        text I18n.t('activerecord.pdfs.energy_pdf.total_consumed_electricity'), align: :center, size: @text_size
        move_down 5
        text "<b>#{format_energy_value(total_consumed)}</b>", inline_format: true, align: :center, size: @text_size + 2
      end
    end

    # Total Produced Quantity
    bounding_box([panel_width + 10, y_start], width: panel_width, height: panel_height) do
      stroke_bounds
      pad(5) do
        text I18n.t('activerecord.pdfs.energy_pdf.total_produced_quantity'), align: :center, size: @text_size
        move_down 5
        text "<b>#{sum_quantity.round(0)} #{reference_unit}</b>", inline_format: true, align: :center, size: @text_size + 2
      end
    end

    # Average Consumed Electricity per Piece
    bounding_box([(panel_width + 10) * 2, y_start], width: panel_width, height: panel_height) do
      stroke_bounds
      pad(5) do
        text I18n.t('activerecord.pdfs.energy_pdf.average_consumed_electricity_per_piece'), align: :center, size: @text_size
        move_down 5
        text "<b>#{format_energy_value(average_consumed)} / #{reference_unit}</b>", inline_format: true, align: :center, size: @text_size + 2
      end
    end
    move_down panel_height + 10
  end

  # --- Ratio Daily Consumed Electricity Section ---
  def draw_ratio_daily_consumed_electricity_section(data)
    return unless data && data[:average_daily_consumed_electricity].present?

    move_down 20
    text "<b>#{I18n.t('activerecord.pdfs.energy_pdf.ratio_daily_consumed_electricity_title')}</b>",
         size: @section_header_size, inline_format: true, align: :center
    move_down 10

    table_headers = [
      I18n.t('activerecord.pdfs.energy_pdf.date'),
      "#{I18n.t('activerecord.pdfs.energy_pdf.average_consumed_electricity')} / #{I18n.t('activerecord.attributes.production.piece')}"
    ]

    table_data = [table_headers] + data[:average_daily_consumed_electricity].sort.map do |date, avg_value|
      [
        date,
        format_energy_value(avg_value)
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
      columns([1]).align = :right
    end
    move_down 20
  end

  # --- Individual Sensor Energy Section ---
  def draw_sensor_energy_section(data)
    return unless data && data[:sensor_name].present?

    move_down 20
    text "<b>#{data[:sensor_name]}</b>", size: @section_header_size, inline_format: true, align: :center
    move_down 10

    total_consumed = data[:total_consumed_electricity]
    if total_consumed.present?
      text "<b>#{I18n.t('activerecord.pdfs.energy_pdf.total_consumed_electricity')}: #{format_energy_value(total_consumed)}</b>",
           size: @text_size + 2, inline_format: true, align: :center
      move_down 10
    end

    if data[:daily_energy_grouped].present? && data[:daily_energy_grouped].any?
      table_headers = [
        I18n.t('activerecord.pdfs.energy_pdf.date'),
        I18n.t('activerecord.pdfs.energy_pdf.meter_name'),
        I18n.t('activerecord.pdfs.energy_pdf.consumed_electricity')
      ]

      table_data = [table_headers]
      data[:daily_energy_grouped].each do |meter_name, daily_data_points|
        daily_data_points.each do |date, value, _meter_id|
          table_data << [date, meter_name, format_energy_value(value)]
        end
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

        columns([0, 1]).align = :left
        columns([2]).align = :right
      end
    else
      text I18n.t('activerecord.pdfs.energy_pdf.no_data'), align: :center, size: @text_size, style: :italic
    end
    move_down 20
  end
end
