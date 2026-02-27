class ProductionPdf < Prawn::Document
  include ActionView::Helpers::NumberHelper

  def initialize(current_company, production, previous_productions = [])
    super(page_size: 'A4', page_layout: :portrait, margin: [50, 50, 50, 70])
    @current_company = current_company
    @current_date = Time.zone.now.strftime('%FT%R')
    @production = production
    @header_size = 18
    @label_size = 12
    @caption_size = 10
    @text_size = 11
    @production_path = "/productions/#{production.id}"
    @product_path = if production.product
                      "/articles/#{production.product.id}"
                    else
                      (production.operation&.product ? "/articles/#{production.operation.product.id}" : '#')
                    end
    @batche_path = '/batches/'
    @previous_productions = previous_productions
    title(production)
    body(production)
    footer
  end

  def title(production)
    stroke_horizontal_rule
    move_down 5

    table_data = [
      [
        { image: Rails.root.join('app/assets/images/logo.png'), image_width: 50, image_height: 50 },
        sub_table(production)
      ]
    ]

    table(table_data, column_widths: [70, bounds.width - 70], cell_style: { borders: [], inline_format: true })

    move_down 5
    stroke_horizontal_rule
    move_down 5
  end

  def details_section(production)
    table_data = [
      [I18n.t('activerecord.pdfs.production_pdf.workorder'), production.workorder&.reference.presence || production.workorder&.order&.customized_number || '-'],
      (production.order ? [I18n.t('activerecord.pdfs.production_pdf.order'), production.order.beautiful_number || '-'] : nil),
      [I18n.t('activerecord.pdfs.production_pdf.machine'), production.machine&.name || '-'],
      [I18n.t('activerecord.pdfs.production_pdf.responsible'), production.user&.full_name || '-'],
      (if production.validation_agent_id
         begin
           agent = User.find(production.validation_agent_id)
           [I18n.t('activerecord.pdfs.production_pdf.validation_agent'), agent ? "#{agent.firstname} #{agent.lastname}" : '-']
         end
       end)
    ].compact
    text I18n.t('activerecord.pdfs.production_pdf.details'), size: @header_size, style: :bold
    move_down 10
    table(table_data, width: bounds.width) do
      row(0..-1).borders = [:bottom]
      row(0..-1).border_width = 0.5
      column(0).font_style = :bold
      column(0).align = :left
      column(1).align = :right
    end
  end

  def production_costs_section(production)
    text I18n.t('activerecord.pdfs.production_pdf.production_costs'), size: @header_size, style: :bold
    move_down 10
    cost_data = [
      [I18n.t('activerecord.pdfs.production_pdf.machine_cost'), production.calculate_machine_cost&.round(2) || '0'],
      [I18n.t('activerecord.pdfs.production_pdf.labor_cost'), production.operator_allocations_cost&.round(2) || '0'],
      [I18n.t('activerecord.pdfs.production_pdf.energy_cost'), production.consumed_electricity_cost&.round(2) || '0'],
      [I18n.t('activerecord.pdfs.production_pdf.downtime_machine_cost'), production.downtime_machine_cost&.round(3) || '0'],
      [I18n.t('activerecord.pdfs.production_pdf.raw_material_cost_without_waste'), ((production.raw_material_cost || 0) - production.wastes.sum { |waste| waste.calculate_cost || 0 }.to_f).round(2) || '0'],
      [I18n.t('activerecord.pdfs.production_pdf.raw_material_waste_cost'), production.wastes.sum(&:calculate_cost).to_f.round(3) || '0']
    ]
    table(cost_data, width: bounds.width) do
      row(0..-1).borders = [:bottom]
      row(0..-1).border_width = 0.5
      column(0).font_style = :bold
      column(0).align = :left
      column(1).align = :right
    end
  end

  def production_details_section(production)
    unit = production.product.unit
    table_data = [
      [@current_company.quantity.presence || I18n.t('activerecord.pdfs.production_pdf.quantity_conforme'), value_with_unit(production.quantity || '0', unit)],
      [@current_company.defective_quantity.presence || I18n.t('activerecord.pdfs.production_pdf.non_conforme_quantity'), value_with_unit(production.defective_quantity || '0', unit)],
      [I18n.t('activerecord.attributes.production.total_qty'), value_with_unit(production.total_quantity || '0', unit)],
      [I18n.t('activerecord.pdfs.production_pdf.quantity_pallets'), value_with_unit(production.packaging_quantity || 'N/A', I18n.t('activerecord.pdfs.production_pdf.pallet_unit'))],
      [I18n.t('activerecord.pdfs.production_pdf.quantity_per_pallet'), value_with_unit(production.packaging&.quantity || '0', unit)],
      [I18n.t('activerecord.pdfs.production_pdf.total_weight'), value_with_unit(production.total_weight&.round(3) || 'N/A', 'kg')],
      [I18n.t('activerecord.pdfs.production_pdf.unit_weight'), value_with_unit(production.unit_weight&.round(3) || '0', 'g')],
      [I18n.t('activerecord.pdfs.production_pdf.non_conforme_weight'), value_with_unit(production.defective_weight || 'N/A', unit)],
      [@current_company.global_waste.presence || I18n.t('activerecord.pdfs.production_pdf.scrap'), value_with_unit(production.global_waste || 'N/A', unit)]
    ]

    text I18n.t('activerecord.pdfs.production_pdf.production_details'), size: @header_size, style: :bold
    move_down 10

    table(table_data, width: bounds.width) do
      row(0..-1).borders = [:bottom]
      row(0..-1).border_width = 0.5
      column(0).font_style = :bold
      column(0).align = :left
      column(1).align = :right
    end
  end

  def machine_and_shift_section(production)
    text I18n.t('activerecord.pdfs.production_pdf.machine_and_shift'), size: @header_size, style: :bold
    move_down 10

    table_data = [
      [I18n.t('activerecord.pdfs.production_pdf.machine'), production.machine&.name || '-'],
      [I18n.t('activerecord.pdfs.production_pdf.shift'), production.shift&.name || '-'],
      [I18n.t('activerecord.pdfs.production_pdf.operator'), production.user&.full_name || '-'],
      [I18n.t('activerecord.pdfs.production_pdf.started_at'), I18n.l(production.started_at, format: :short) || '-'],
      [I18n.t('activerecord.pdfs.production_pdf.end_date'), I18n.l(production.date, format: :short) || '-'],
      [I18n.t('activerecord.pdfs.production_pdf.duration'), production.human_readable_duration || '-'],
      [I18n.t('activerecord.pdfs.production_pdf.labor_time'), production.human_readable_labor_time || '-']
    ]

    table(table_data, width: bounds.width) do
      row(0..-1).borders = [:bottom]
      row(0..-1).border_width = 0.5
      column(0).font_style = :bold
      column(0).align = :left
      column(1).align = :right
    end
  end

  def operator_allocations_section(production)
    text I18n.t('activerecord.pdfs.production_pdf.operator_allocations'), size: @header_size, style: :bold
    move_down 10

    operator_allocation_data = production.operator_allocations.map do |allocation|
      if allocation.absent
        [allocation.operator.full_name, "#{allocation.display_from_to} - #{allocation.function.name}", I18n.t('activerecord.pdfs.production_pdf.absent')]
      else
        [allocation.operator.full_name, "#{allocation.display_from_to} - #{allocation.function.name}", '']
      end
    end

    table(operator_allocation_data, width: bounds.width) do
      row(0..-1).borders = [:bottom]
      row(0..-1).border_width = 0.5
      column(0).font_style = :bold
      column(0).align = :left
      column(1).align = :left
      column(2).align = :center
    end
  end

  def last_operation_section(previous_productions)
    return if previous_productions.blank?

    text I18n.t('activerecord.pdfs.production_pdf.previous_operations'), size: @header_size, style: :bold
    move_down 10

    previous_productions.each do |prod|
      rows = [
        [@current_company.batch_number.presence || I18n.t('activerecord.pdfs.production_pdf.batch_number'), prod.batch_number],
        [I18n.t('activerecord.pdfs.production_pdf.product_name'), "#{prod.product&.name || prod.operation&.product&.name} - #{prod.operation&.name}"],
        [I18n.t('activerecord.pdfs.production_pdf.started_at'), I18n.l(prod.started_at, format: :short)],
        [I18n.t('activerecord.pdfs.production_pdf.translated_date'), prod.translated_date],
        [@current_company.quantity.presence || I18n.t('activerecord.pdfs.production_pdf.quantity'), prod.quantity],
        [I18n.t('activerecord.pdfs.production_pdf.total_weight'), prod.total_weight&.round(4)],
        [I18n.t('activerecord.pdfs.production_pdf.duration'), prod.human_readable_duration],
        [I18n.t('activerecord.pdfs.production_pdf.operator'), prod.user&.full_name],
        [I18n.t('activerecord.pdfs.production_pdf.workorder_number'), prod.order&.customized_number || prod.workorder&.order&.customized_number],
        [I18n.t('activerecord.pdfs.production_pdf.machine_name'), prod.machine&.name]
      ]

      table(rows, width: bounds.width, cell_style: { borders: [], padding: [4, 5] }, column_widths: [170, bounds.width - 170]) do
        columns(0).font_style = :bold
      end

      stroke_horizontal_rule
      move_down 10
    end
  end

  def sub_productions_section(production)
    text I18n.t('activerecord.pdfs.production_pdf.sub_productions'), size: @header_size, style: :bold
    move_down 10

    sub_production_data = production.sub_productions.map do |sub_prod|
      [
        sub_prod.product&.name || '-',
        I18n.l(sub_prod.production.started_at, format: :short) || '-',
        sub_prod.production.translated_date || '-',
        sub_prod.quantity.round(2) || '-',
        sub_prod.defective_quantity.round(2) || '-',
        sub_prod.unit || '-',
        sub_prod.production.user&.full_name || '-',
        sub_prod.production.machine.try(:name) || '-'
      ]
    end

    table([[
      I18n.t('activerecord.pdfs.production_pdf.sub_prod_name'),
      I18n.t('activerecord.pdfs.production_pdf.sub_prod_date'),
      I18n.t('activerecord.pdfs.production_pdf.sub_prod_translated_date'),
      I18n.t('activerecord.pdfs.production_pdf.sub_prod_quantity'),
      I18n.t('activerecord.pdfs.production_pdf.sub_prod_defective_quantity'),
      I18n.t('activerecord.pdfs.production_pdf.sub_prod_unit'),
      I18n.t('activerecord.pdfs.production_pdf.sub_prod_operator'),
      I18n.t('activerecord.pdfs.production_pdf.sub_prod_machine')
    ]] + sub_production_data, width: bounds.width) do
      row(0).font_style = :bold
      row(0).background_color = 'DDDDDD'
      row(0..-1).borders = [:bottom]
      row(0..-1).border_width = 0.5
      column(0).font_style = :bold
      column(0).align = :left # Labels aligned to the left
      columns(1..-1).align = :right # Values aligned to the right
    end
  end

  def downtimes_section(production)
    text I18n.t('activerecord.pdfs.production_pdf.downtimes'), size: @header_size, style: :bold
    move_down 10

    downtime_data = production.downtimes.map do |downtime|
      [
        downtime.downtime_issue.slug || '-',
        I18n.l(downtime.started_at, format: :short) || '-',
        I18n.l(downtime.end_datetime, format: :short) || '-',
        (downtime.planned ? I18n.t('activerecord.pdfs.production_pdf.planned_downtime') : I18n.t('activerecord.pdfs.production_pdf.not_planned')).to_s,
        "#{downtime.duration.to_i} #{I18n.t('activerecord.pdfs.production_pdf.hours')}" || '-',
        downtime.machine&.name || '-'
      ]
    end

    table([[
      I18n.t('activerecord.pdfs.production_pdf.issue'),
      I18n.t('activerecord.pdfs.production_pdf.start_time'),
      I18n.t('activerecord.pdfs.production_pdf.end_time'),
      I18n.t('activerecord.pdfs.production_pdf.planned'),
      I18n.t('activerecord.pdfs.production_pdf.duration'),
      I18n.t('activerecord.pdfs.production_pdf.machine')
    ]] + downtime_data, width: bounds.width) do
      row(0).font_style = :bold
      row(0).background_color = 'DDDDDD'
      row(0..-1).borders = [:bottom]
      row(0..-1).border_width = 0.5
      column(0).font_style = :bold
      column(0).align = :left
      columns(1..-1).align = :right
    end
  end

  def consumed_articles_section(production)
    text I18n.t('activerecord.pdfs.production_pdf.consumed_articles'), size: @header_size, style: :bold
    move_down 10

    consumed_articles_data = production.consumed_articles.map do |consumed_article|
      [
        consumed_article.product.try(:name) || '-',
        consumed_article.quantity&.round(5) || '0',
        consumed_article.cost&.round(3) || '0',
        consumed_article.unit || '-',
        "#{consumed_article.scrap_rate} %" || '-',
        if consumed_article.product.productions.size < 2
          batch = consumed_article.product.productions&.first&.batch
          if batch
            "<font name='Helvetica'><color rgb='0000FF'><u><a href='#{@batche_path}#{batch.id}'>#{batch.number}</a></u></color></font>"
          end
        else
          I18n.t('activerecord.pdfs.production_pdf.multiple')
        end
      ]
    end

    table([
      [
        I18n.t('activerecord.attributes.consumed_article.product'),
        I18n.t('activerecord.attributes.consumed_article.quantity'),
        I18n.t('activerecord.attributes.consumed_article.cost'),
        I18n.t('activerecord.attributes.consumed_article.unit'),
        I18n.t('activerecord.attributes.consumed_article.scrap_rate'),
        I18n.t('activerecord.attributes.consumed_article.batch')
      ]
    ] + consumed_articles_data, width: bounds.width, cell_style: { inline_format: true }) do
      row(0).font_style = :bold
      row(0).background_color = 'DDDDDD'
      row(0..-1).borders = [:bottom]
      row(0..-1).border_width = 0.5
      column(0).font_style = :bold
      column(0).align = :left
      columns(1..-1).align = :right
    end
  end

  def custom_properties_section(production)
    return if production.custom_properties.blank?

    text I18n.t('activerecord.pdfs.production_pdf.custom_properties'), size: @header_size, style: :bold
    move_down 10
    custom_properties_data = production.custom_properties.map do |key, value|
      [key.humanize, value.to_s]
    end

    table([[
      I18n.t('activerecord.pdfs.production_pdf.property'),
      I18n.t('activerecord.pdfs.production_pdf.value')
    ]] + custom_properties_data, width: bounds.width) do
      row(0).font_style = :bold
      row(0).background_color = 'DDDDDD'
      row(0..-1).borders = [:bottom]
      row(0..-1).border_width = 0.5
      column(0).align = :left
      columns(1..-1).align = :right
    end
    move_down 22
  end

  def category_consumed_articles_section
    return if @production.category_consumed_articles.blank?

    text I18n.t('manufacturing.productions.category_consumed_articles.consumed_articles_per_product_category'), size: @header_size, style: :bold
    move_down 10

    rows = [
      I18n.t('activerecord.attributes.category_consumed_article.category_name'),
      I18n.t('activerecord.attributes.category_consumed_article.total_quantity'),
      I18n.t('activerecord.attributes.category_consumed_article.waste_rate'),
      I18n.t('activerecord.attributes.category_consumed_article.loss_rate')
    ]
    category_consumed_articles_data = @production.category_consumed_articles.map do |category_consumed_article|
      [
        category_consumed_article.product_category&.name || '-',
        category_consumed_article.quantity&.round(5),
        "#{number_to_percentage(category_consumed_article.waste_rate&.round(2) || 0)} #{category_consumed_article.unit}",
        number_to_percentage(category_consumed_article.loss_rate&.round(2) || 0)
      ]
    end

    table([rows] + category_consumed_articles_data, width: bounds.width, cell_style: { inline_format: true }) do
      row(0).font_style = :bold
      row(0).background_color = 'DDDDDD'
      row(0..-1).borders = [:bottom]
      row(0..-1).border_width = 0.5
      column(0).font_style = :bold
      column(0).align = :left
      columns(1..-1).align = :right
    end
  end

  def body(production)
    move_down 22
    details_section(production)
    move_down 22
    production_costs_section(production) if @current_company.cost_feature?
    move_down 22
    production_details_section(production)
    move_down 22
    custom_properties_section(production)
    move_down 22
    machine_and_shift_section(production)
    move_down 22
    last_operation_section(@previous_productions)
    if production.operator_allocations.any?
      operator_allocations_section(production)
      move_down 22
    end
    if production.bom&.operations&.any?
      move_down 22
    end
    if production.sub_productions.any?
      sub_productions_section(production)
      move_down 22
    end
    if production.downtimes.any?
      downtimes_section(production)
      move_down 22
    end
    if production.consumed_articles.any?
      consumed_articles_section(production)
      move_down 22
    end
    category_consumed_articles_section
    production_wastes_section(production)
  end

  def production_wastes_section(production)
    return unless production.wastes.any?

    text I18n.t('activerecord.pdfs.production_pdf.wastes'), size: @header_size, style: :bold
    move_down 10

    waste_data = production.wastes.map do |waste|
      [
        waste.product.try(:name) || '-',
        waste.quantity.to_f.round(5) || '0',
        waste.calculate_cost.to_f.round(3) || '0',
        waste.scrap_quantity ? waste.scrap_quantity.to_f.round(5) : '-',
        waste.unit || '-',
        I18n.t("activerecord.attributes.waste.#{waste.waste_type}") || '-'
      ]
    end

    table([[
      I18n.t('activerecord.attributes.waste.product'),
      I18n.t('activerecord.attributes.waste.quantity'),
      I18n.t('activerecord.attributes.waste.cost'),
      I18n.t('activerecord.attributes.waste.scrap_quantity'),
      I18n.t('activerecord.attributes.waste.unit'),
      I18n.t('activerecord.attributes.waste.type')
    ]] + waste_data, width: bounds.width) do
      row(0).font_style = :bold
      row(0).background_color = 'DDDDDD'
      row(0..-1).borders = [:bottom]
      row(0..-1).border_width = 0.5
      column(0).align = :left
      columns(1..-1).align = :right
    end
    move_down 22
  end

  def sub_table(production)
    data = [
      ["<font name='Helvetica'><color rgb='0000FF'><u><a href='#{@production_path}'>Production - #{production.number}</a></u></color></font>"],
      ["<a href='#{@product_path}'><font name='Helvetica'><color rgb='0000FF'><u>#{production.product ? I18n.t('activerecord.pdfs.production_pdf.product') : I18n.t('activerecord.pdfs.production_pdf.Current_operation')}: " \
      "#{production.product&.name || production.operation&.name}</u></color></font></a>"],
      ["Date: #{I18n.l(production.date, format: :long)}"]
    ]

    make_table(data, column_widths: [bounds.width - 80], cell_style: { borders: [], inline_format: true }) do
      row(0).font_style = :bold
      row(1).font_style = :bold
    end
  end

  def line_items(length)
    table line_item_rows do
      row(0).font_style = :bold
      row(0).font = 'Helvetica'
      row(0).color = 'DDDDDD'
      columns(1..3).align = :right
      self.row_colors = %w[DDDDDD FFFFFF]
      self.column_widths = [340, 140]
      row(0..length).size = @text_size
      row(0..length).padding = 10
      row(0).size = @title_size
      self.header = true
    end
  end

  def footer
    stroke_horizontal_rule
    move_down 10
  end

  def value_with_unit(value, unit, default: 'N/A')
    return default if value.blank?

    "#{value} #{unit}"
  end
end
