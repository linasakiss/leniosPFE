require 'axlsx'

class MrpXlsx
  def initialize(workorders_mrp, global_mrp)
    @workorders_mrp = workorders_mrp
    @global_mrp = global_mrp
  end

  def generate
    package = Axlsx::Package.new
    workbook = package.workbook
    styles = workbook.styles
    header_style = styles.add_style(b: true, bg_color: 'DDDDDD', alignment: { horizontal: :center })
    wrap_style = styles.add_style(alignment: { horizontal: :center, vertical: :center, wrap_text: true })

    package.workbook.add_worksheet(name: 'MRP') do |sheet|
      # En-têtes

      headers = [
        I18n.t('activerecord.pdfs.mrp_pdf.components'),
        I18n.t('activerecord.pdfs.mrp_pdf.existing_stock'),
        I18n.t('activerecord.pdfs.mrp_pdf.required_quantity'),
        I18n.t('activerecord.pdfs.mrp_pdf.projected_stock'),
        I18n.t('activerecord.pdfs.mrp_pdf.remaining_per_workorder')
      ]
      sheet.add_row headers, style: header_style

      @global_mrp.each do |component_id, quantity_required|
        component = Product.find(component_id)
        existing_stock = component&.quantity || 0
        projected_stock = existing_stock - quantity_required

        remaining = component&.quantity || 0
        workorders_info = []

        @workorders_mrp.each do |wo_mrp|
          workorder, components = wo_mrp.first
          next unless components.key?(component_id)

          required_quantity = components[component_id]
          workorders_info << [
            workorder.beautiful_name,
            required_quantity,
            workorder.order.duedate&.strftime('%d/%m/%Y'),
            "Remaining: #{remaining.round(3)}"
          ].join(' | ')
          remaining -= required_quantity
        end

        if workorders_info.size > 1
          start_row_index = sheet.rows.size
          workorders_info.each_with_index do |info, idx|
            if idx.zero?
              sheet.add_row [
                component&.name,
                existing_stock.round(3),
                quantity_required.round(3),
                projected_stock.round(3),
                info
              ], style: wrap_style
            else
              sheet.add_row [nil, nil, nil, nil, info], style: wrap_style
            end
          end
          end_row_index = sheet.rows.size - 1
          sheet.merge_cells "A#{start_row_index + 1}:A#{end_row_index + 1}"
          sheet.merge_cells "B#{start_row_index + 1}:B#{end_row_index + 1}"
          sheet.merge_cells "C#{start_row_index + 1}:C#{end_row_index + 1}"
          sheet.merge_cells "D#{start_row_index + 1}:D#{end_row_index + 1}"
        else
          sheet.add_row [
            component&.name,
            existing_stock.round(3),
            quantity_required.round(3),
            projected_stock.round(3),
            workorders_info.first
          ], style: wrap_style
        end
      end
    end

    package.to_stream.read
  end
end
