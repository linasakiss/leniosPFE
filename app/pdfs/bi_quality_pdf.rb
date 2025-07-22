class BiQualityPdf < Prawn::Document
  def initialize(defects:, totals:, since_date:, till_date:, operation_quality_controls:, quality_operations:)
    super(top_margin: 40)
    Prawn::Fonts::AFM.hide_m17n_warning = true
    @operation_quality_controls = operation_quality_controls
    @quality_operations = quality_operations
    @current_company = Company.find_by(subdomain: Apartment::Tenant.current)
    @defects = defects
    @totals = totals
    @since_date = since_date
    @till_date = till_date
    @header_size = 18
    @current_date = Time.zone.now.strftime('%F %R')
    header
    summary_boxes
    defects_table
    render_defect_details_tables
  end

  def header
    stroke_horizontal_rule
    move_down 5

    logo_path = Rails.root.join('app/assets/images/logo.png')
    logo_width = 50
    logo_height = 50
    logo_cell_content = if File.exist?(logo_path)
                          { image: logo_path, image_width: logo_width, image_height: logo_height }
                        else
                          { content: '<b>LOGO MISSING</b>', size: @caption_size, inline_format: true }
                        end

    title_cell_content = "<b>#{@current_company.name.to_s.upcase}</b>\n" \
                         "<font size='#{@header_size - 2}'><b>#{I18n.t('activerecord.pdfs.quality_pdf.title')}</b></font>"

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
      column(0..2).valign = :middle
    end

    move_down 5
    stroke_horizontal_rule
    move_down 20
  end

  def summary_boxes
    box_width = (bounds.width - 30) / 4.0
    boxes = [
      { label: 'Total Checks', value: @totals[:total_checks] },
      { label: 'Conformities', value: @totals[:conform] },
      { label: 'Non-Conformities', value: @totals[:non_conform] },
      { label: 'Non-Conformity Rate', value: "#{@totals[:rate]} %" }
    ]

    start_y = cursor
    box_height = 70
    radius = 10

    boxes.each_with_index do |box, i|
      x = i * (box_width + 10)
      bounding_box([x, start_y], width: box_width, height: box_height) do
        fill_color 'f0f0f0'
        rounded_rectangle([0, box_height], box_width, box_height, radius)
        fill
        stroke_color '000000'
        rounded_rectangle([0, box_height], box_width, box_height, radius)
        stroke
        fill_color '000000'
        move_down 10
        text box[:label], size: 12, align: :center, style: :bold
        move_down 10
        text box[:value].to_s, size: 18, align: :center, style: :bold, color: '0073e6'
      end
    end

    move_down 40
  end

  def defects_table
    table_data = [['Control Criteria', 'Control Performed', 'Conformities', 'No Conformities', 'Non-Conformity Rate']]

    @defects.each do |defect|
      table_data << [
        "<b>#{defect.name}</b>",
        defect.total_checks,
        defect.conform_quantity,
        defect.non_conform_quantity,
        "#{defect.non_conformity_rate} %"
      ]
    end

    table(table_data,
          header: true,
          row_colors: %w[F9F9F9 FFFFFF],
          width: bounds.width,
          cell_style: {
            inline_format: true,
            overflow: :shrink_to_fit,
            size: 10,
            min_font_size: 8
          }) do
      row(0).font_style = :bold
      row(0).background_color = 'D0E0FF'
      columns(1..4).align = :center
      cells.padding = 8
      cells.borders = [:bottom]
    end

    move_down 30
  end

  def render_defect_details_tables
    col_widths = [
      bounds.width * 0.1,  # Prod. No.
      bounds.width * 0.15, # Product
      bounds.width * 0.1,  # Machine
      bounds.width * 0.15, # Date/Time
      bounds.width * 0.2,  # Operator
      bounds.width * 0.1,  # Control Type
      bounds.width * 0.1,  # Notice
      bounds.width * 0.1   # Value
    ]

    @defects.each do |defect|
      quality_defect = QualityDefect.includes(quality_checks: %i[production product machine user]).find(defect.id)
      text "Details for: #{quality_defect.name}", size: 14, style: :bold
      move_down 5

      data = [['Prod. No.', 'Product', 'Machine', 'Date/Time', 'Operator', 'Control Type', 'Notice', 'Value']]

      quality_defect.quality_checks.each do |qc|
        prod = qc.production
        product = qc.product
        machine = qc.machine
        user = qc.user
        operation_id = prod && (@quality_operations[prod.bom_id] || @quality_operations[prod.operation_id])
        op_qc = @operation_quality_controls[[operation_id, qc.quality_defect_id]]

        value_str =
          if qc.conform.nil?
            if op_qc && qc.value
              if qc.value.between?(op_qc.v_min, op_qc.v_max)
                "<color rgb='008800'>#{qc.value}</color>"
              else
                "<color rgb='cc0000'>#{qc.value}</color>"
              end
            else
              qc.value.to_s || 'N/A'
            end
          else
            qc.conform ? "<color rgb='008800'>Conform</color>" : "<color rgb='cc0000'>Non-Conform</color>"
          end

        data << [
          prod&.batch_number || 'N/A',
          product&.name.present? ? "<b>#{product.name}</b>" : 'N/A',
          machine&.name || 'N/A',
          qc.dateTime.strftime('%Y-%m-%d %H:%M:%S'),
          user&.full_name || 'N/A',
          qc.control_type == '0' ? 'Auto control' : 'Quality agent',
          qc.note.presence || 'N/A',
          value_str
        ]
      end

      table(data,
            header: true,
            row_colors: %w[ffffff f0f0f0],
            width: bounds.width,
            column_widths: col_widths,
            cell_style: {
              inline_format: true,
              overflow: :shrink_to_fit,
              size: 10,
              min_font_size: 8
            }) do
        row(0).background_color = 'D0E0FF'
        row(0).font_style = :bold
        cells.padding = 5
        cells.borders = [:bottom]
      end

      move_down 30
    end
  end
end
