class MrpPdf
  def initialize(workorders_mrp, global_mrp)
    @workorders_mrp = workorders_mrp
    @global_mrp = global_mrp
    @caption_size = 10
  end

  def generate
    Prawn::Document.new(page_size: 'A4', margin: [50, 50, 50, 70]) do |pdf|
      # --- HEADER ---
      pdf.stroke_horizontal_rule
      pdf.move_down 5

      logo_path = Rails.root.join('app/assets/images/logo_v2.png')
      logo_width = 70
      logo_height = 70
      logo_cell_content = if File.exist?(logo_path)
                            { image: logo_path, image_width: logo_width, image_height: logo_height }
                          else
                            { content: '<b>LOGO MISSING</b>', size: @caption_size, inline_format: true }
                          end

      title_cell_content = "<b>#{I18n.t('activerecord.pdfs.mrp_pdf.title')}</b>"
      right_content = [I18n.t('activerecord.pdfs.mrp_pdf.generated_at', time: Time.zone.now.strftime('%d/%m/%Y %H:%M'))]
      table_data = [
        [
          logo_cell_content,
          { content: title_cell_content, inline_format: true, align: :center },
          { content: right_content.join("\n"), inline_format: true, align: :right }
        ]
      ]

      total_width = pdf.bounds.width
      logo_col_width = logo_width + 10
      title_col_width = total_width * 0.4
      right_col_width = total_width - logo_col_width - title_col_width

      pdf.table(table_data, column_widths: [logo_col_width, title_col_width, right_col_width]) do
        cells.borders = []
        cells.padding = 2
        column(0).valign = :middle
        column(1).valign = :middle
        column(2).valign = :middle
      end

      pdf.move_down 5
      pdf.stroke_horizontal_rule
      pdf.move_down 10

      # --- BODY ---
      headers = [
        I18n.t('activerecord.pdfs.mrp_pdf.components'),
        I18n.t('activerecord.pdfs.mrp_pdf.existing_stock'),
        I18n.t('activerecord.pdfs.mrp_pdf.required_quantity'),
        I18n.t('activerecord.pdfs.mrp_pdf.projected_stock'),
        I18n.t('activerecord.pdfs.mrp_pdf.remaining_per_workorder')
      ]
      data = [headers]

      @global_mrp.each do |component_id, quantity_required|
        component = Product.find_by(id: component_id)
        existing_stock = component&.quantity || 0
        projected_stock = existing_stock - quantity_required

        row = [
          component&.name || "ID #{component_id}",
          existing_stock.round(3),
          quantity_required.round(3),
          projected_stock.round(3)
        ]

        workorders_info = []
        @workorders_mrp.each do |wo_mrp|
          workorder, components = wo_mrp.first
          next unless components.key?(component_id)

          required_quantity = components[component_id]
          workorders_info << [
            workorder.beautiful_name,
            required_quantity,
            workorder.order.duedate&.strftime('%d/%m/%Y')
          ].join(' | ')
        end

        row << workorders_info.join("\n")
        data << row
      end

      pdf.table(data, header: true, width: pdf.bounds.width) do
        row(0).font_style = :bold
        self.row_colors = %w[DDDDDD FFFFFF]
        self.cell_style = { size: 10, inline_format: true, align: :center, valign: :center }
      end
    end.render
  end
end
