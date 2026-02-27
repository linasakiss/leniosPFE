# app/pdfs/categories_products_pdf.rb
class CategoriesProductsPdf < Prawn::Document
  def initialize(categories_products, categories_products_quantity, categories_products_defective_quantity, categories_products_non_conformity_rate, since_date, till_date)
    super(page_size: 'A4', page_layout: :landscape, margin: [50, 50, 50, 70])
    @current_company = Company.find_by(subdomain: Apartment::Tenant.current)
    @categories_products = categories_products # Array of category objects
    @categories_products_quantity = categories_products_quantity # Hash of category_name => { product_name => quantity }
    @categories_products_defective_quantity = categories_products_defective_quantity # Hash of category_name => { product_name => defective_quantity }
    @categories_products_non_conformity_rate = categories_products_non_conformity_rate # Hash of category_name => { product_name => rate }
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
                        "<font size='#{@header_size - 2}'><b>#{I18n.t('activerecord.pdfs.categories_products_pdf.title')}</b></font>"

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
    @categories_products.each do |category|
      product_quantities = @categories_products_quantity[category.name]
      defective_quantities = @categories_products_defective_quantity[category.name]
      non_conformity_rates = @categories_products_non_conformity_rate[category.name]

      text "<b>#{I18n.t('activerecord.attributes.production.product_category')}: #{category.name}</b>", size: @category_header_size, inline_format: true

      move_down 5

      if product_quantities.present? && product_quantities.any?
        table_headers = [
          I18n.t('activerecord.attributes.production.product'),
          (@current_company.quantity.presence || I18n.t('activerecord.attributes.production.quantity')),
          @current_company.defective_quantity.presence || I18n.t('activerecord.attributes.production.defective_quantity'),
          I18n.t('activerecord.attributes.product_categories.non_conformity_rate')
        ]

        total_quantity = product_quantities.values.sum
        total_defective = defective_quantities.values.sum
        total_rate = total_quantity.positive? ? (total_defective.to_f / total_quantity) * 100 : 0

        category_table_data = [table_headers]

        category_table_data << [
          "<b>#{I18n.t('activerecord.pdfs.general.total')}</b>",
          "<b>#{total_quantity.round(0)}</b>",
          "<b>#{total_defective.round(2)}</b>",
          "<b>#{total_rate.round(2)}%</b>"
        ]

        product_quantities.each do |product_name, quantity|
          defective_q = defective_quantities[product_name] || 0
          non_conformity_r = non_conformity_rates[product_name] || 0
          category_table_data << [
            product_name,
            quantity.round(0),
            defective_q.round(2),
            "#{non_conformity_r.round(2)}%"
          ]
        end

        table(category_table_data, header: true, width: bounds.width) do
          row(0).font_style = :bold
          row(0).background_color = 'DDDDDD'
          row(0).align = :center
          row(0).valign = :middle

          row(1).font_style = :bold
          row(1).background_color = 'F0F0F0'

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
        text I18n.t('activerecord.pdfs.categories_products_pdf.no_products_in_category'), size: @text_size, style: :italic
      end
      move_down 20
    end
  end

  def add_chart_section
    start_new_page

    move_down 30
    text "<b>#{I18n.t('activerecord.pdfs.categories_products_pdf.products_categories_percentage')}</b>",
         size: @category_header_size, inline_format: true, align: :center
    move_down 20

    chart_data = nested_hash_to_percentage(@categories_products_quantity)
    total_sum = chart_data.values.sum.to_f

    if total_sum.zero?
      text I18n.t('activerecord.pdfs.categories_products_pdf.no_chart_data'), align: :center, size: @text_size
      return
    end

    chart_radius = 100
    chart_center_x = bounds.width / 2
    chart_center_y = cursor - chart_radius - 10

    current_angle = 0
    color_index = 0
    chart_data.each do |_category_name, value|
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
    text "<b>#{I18n.t('activerecord.pdfs.categories_products_pdf.legend')}</b>", size: @caption_size, inline_format: true, align: :center

    move_down 5

    color_index = 0
    chart_data.each do |category_name, value|
      percentage = (value.to_f / total_sum) * 100

      prawn_color = @chart_default_colors[color_index % @chart_default_colors.length]

      fill_color prawn_color
      box_y = cursor
      box_size = 10
      fill_rectangle [legend_x, box_y], box_size, box_size
      stroke_rectangle [legend_x, box_y], box_size, box_size

      # Draw text aligned next to the box
      text_box "#{category_name} (#{percentage.round(2)}%)",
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

  def nested_hash_to_percentage(data)
    flat_data = {}
    data.each do |key, nested_hash|
      flat_data[key] = nested_hash.values.sum
    end
    flat_data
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
