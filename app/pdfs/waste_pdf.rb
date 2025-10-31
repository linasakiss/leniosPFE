class WastePdf < Prawn::Document
  def initialize(categories, categories_components_quantity, categories_components_waste, since_date, till_date, categories_components_quantity_calculated = {})
    super(page_size: 'A4', margin: [50, 50, 50, 70])
    @current_company = Company.find_by(subdomain: Apartment::Tenant.current)
    @categories = categories
    @categories_components_quantity = categories_components_quantity
    @categories_components_waste = categories_components_waste
    @categories_components_quantity_calculated = categories_components_quantity_calculated
    @since_date = since_date
    @till_date = till_date
    @current_date = Time.zone.now.strftime('%F %R')
    @header_size = 18
    @text_size = 9
    @caption_size = 10
    @category_header_size = 12

    header
    body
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
                        "<font size='#{@header_size - 2}'><b>#{I18n.t('activerecord.pdfs.waste_pdf.title', default: 'Waste Report')}</b></font>"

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
    move_down 20
    @categories.each do |category|
      consumed_quantities = @categories_components_quantity[category.name]
      waste_quantities = @categories_components_waste[category.name]

      text "<b>#{I18n.t('activerecord.attributes.production.product_category')}: #{category.name}</b>", size: @category_header_size, inline_format: true
      move_down 5

      if consumed_quantities.present? && consumed_quantities.any?
        table_headers = [
          I18n.t('activerecord.attributes.production.product'),
          I18n.t('activerecord.attributes.production.consumed_quantity', default: 'Consumed Quantity'),
          I18n.t('activerecord.attributes.production.qty_theoretical', default: 'Qty Theoretical'),
          I18n.t('activerecord.attributes.production.rate_theoretical', default: 'Rate Theoretical'),
          I18n.t('activerecord.attributes.production.waste_quantity', default: 'Waste Quantity'),
          I18n.t('activerecord.attributes.production.waste_rate', default: 'Waste Rate')
        ]

        calculated_quantities = @categories_components_quantity_calculated[category.name] || {}
        total_consumed = consumed_quantities.values.sum
        total_waste = waste_quantities.values.sum
        total_theoretical = calculated_quantities.values.sum.to_f
        theoretical_rate = total_theoretical.positive? ? (total_consumed / total_theoretical).round(2) : 0
        waste_rate = total_consumed.positive? ? (total_waste.to_f / total_consumed) * 100 : 0

        category_table_data = [table_headers]
        category_table_data << [
          "<b>#{I18n.t('activerecord.pdfs.general.total')}</b>",
          "<b>#{total_consumed.round(2)}</b>",
          "<b>#{total_theoretical.round(2)}</b>",
          "<b>#{theoretical_rate}</b>",
          "<b>#{total_waste.round(2)}</b>",
          "<b>#{waste_rate.round(2)}%</b>"
        ]

        consumed_quantities.each do |(component_name, component_id), quantity|
          waste_q = waste_quantities[component_name] || 0
          theoretical_q = calculated_quantities[component_id] || 0
          theoretical_r = theoretical_q.positive? ? (quantity.to_f / theoretical_q) : 0
          waste_r = quantity.positive? ? (waste_q.to_f / quantity) * 100 : 0
          category_table_data << [
            component_name,
            quantity.round(2),
            theoretical_q.round(2),
            theoretical_r.round(2),
            waste_q.round(2),
            "#{waste_r.round(2)}%"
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
          columns([1, 2, 3, 4, 5]).align = :right
        end
      else
        text I18n.t('activerecord.pdfs.waste_pdf.no_products_in_category', default: 'No products in this category'), size: @text_size, style: :italic
      end
    end
  end
end
