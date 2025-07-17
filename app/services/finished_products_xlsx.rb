require 'axlsx'

class FinishedProductsXlsx
  def initialize(data:, period:, totals: {})
    @product_quantities = data[:product_quantities]
    @product_durations = data[:product_durations]
    @product_quantities_percentage = data[:product_quantities_percentage]
    @since = period[:since]
    @till = period[:till]
    @totals = totals
  end

  def generate
    package = Axlsx::Package.new
    workbook = package.workbook

    styles = workbook.styles
    header_style = styles.add_style(b: true, bg_color: 'DDDDDD', alignment: { horizontal: :center })
    total_header_style = styles.add_style(b: true, bg_color: 'FCE4D6', alignment: { horizontal: :center })
    total_value_style = styles.add_style(b: false, alignment: { horizontal: :center })

    workbook.add_worksheet(name: 'Finished Products') do |sheet|
      # Top horizontal total bar
      sheet.add_row ['Total Qty Compliant', 'Total Machine Duration'], style: total_header_style
      sheet.add_row [@totals[:qty].round(2), format_duration(@totals[:duration])], style: total_value_style
      sheet.add_row [] # Spacer row

      # Table headers
      sheet.add_row ['Article', 'Reference', 'Qty Compliant', 'Machine Duration', 'Capacity (pcs/h)'], style: header_style

      # Table content
      @product_quantities.sort.each do |((name, reference), quantity)|
        duration = @product_durations[name] || 0
        capacity = duration.zero? ? 0 : (quantity / duration).round(2)
        sheet.add_row [
          name,
          reference.presence || 'N/A',
          quantity.round(2),
          duration.round(2),
          capacity
        ]
      end
    end

    package.to_stream.read
  end

  private

  def format_duration(hours)
    h = hours.floor
    m = ((hours - h) * 60).round
    "#{h} h #{m} m"
  end
end
