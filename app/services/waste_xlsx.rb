class WasteXlsx
  include SpreadsheetArchitect

  def initialize(categories, categories_components_quantity, categories_components_waste, categories_components_quantity_calculated)
    @categories = categories
    @categories_components_quantity = categories_components_quantity
    @categories_components_waste = categories_components_waste
    @categories_components_quantity_calculated = categories_components_quantity_calculated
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
      'Category',
      'Product',
      'Consumed Quantity',
      'Qty Theoretical',
      'Rate Theoretical',
      'Wasted Quantity',
      'Waste Rate (%)'
    ]
  end

  def data
    rows = []
    @categories.each do |category|
      category_name = category.name
      consumed = @categories_components_quantity[category_name] || {}
      wasted = @categories_components_waste[category_name] || {}
      calculated = @categories_components_quantity_calculated[category_name] || {}

      consumed.each do |(component_name, component_id), consumed_qty|
        wasted_qty = wasted[component_name] || 0
        theoretical_qty = calculated[component_id] || 0
        theoretical_rate = theoretical_qty.positive? ? (consumed_qty.to_f / theoretical_qty).round(2) : 0
        waste_rate = consumed_qty.positive? ? ((wasted_qty.to_f / consumed_qty) * 100).round(2) : 0

        rows << [
          category_name,
          component_name,
          consumed_qty.round(2),
          theoretical_qty.round(2),
          theoretical_rate,
          wasted_qty.round(2),
          waste_rate
        ]
      end
    end
    rows
  end
end
