class SemiFinishedXlsx
  include SpreadsheetArchitect

  def initialize(product_quantities, product_durations, product_quantities_percentage, since_date, till_date)
    @product_quantities = product_quantities
    @product_durations = product_durations
    @product_quantities_percentage = product_quantities_percentage.is_a?(Array) ? product_quantities_percentage.to_h : product_quantities_percentage
    @since_date = since_date
    @till_date = till_date
  end

  def generate
    SpreadsheetArchitect.to_xlsx(
      headers: headers,
      data: data
    )
  end

  private

  def headers
    [
      'Product',
      'Reference',
      'Quantity',
      'Duration',
      'Capacity',
      'Percentage (%)'
    ]
  end

  def data
    rows = []
    @product_quantities.sort.each do |(product_name, reference), quantity|
      duration = @product_durations[product_name] || 0
      capacity = duration.nil? || duration.zero? ? 0 : (quantity / duration).round
      percentage = @product_quantities_percentage[[product_name, reference]] || 0
      rows << [
        product_name,
        reference || 'N/A',
        quantity.round(3),
        duration.round(2),
        capacity,
        percentage.round(2)
      ]
    end
    rows
  end
end
