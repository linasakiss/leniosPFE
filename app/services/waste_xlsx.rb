class WasteXlsx
  include SpreadsheetArchitect

  def initialize(categories, categories_components_quantity, categories_components_waste)
    @categories = categories
    @categories_components_quantity = categories_components_quantity
    @categories_components_waste = categories_components_waste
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
      all_products = (consumed.keys + wasted.keys).uniq
      all_products.each do |product|
        consumed_qty = consumed[product] || 0
        wasted_qty = wasted[product] || 0
        waste_rate = consumed_qty.positive? ? ((wasted_qty.to_f / consumed_qty) * 100).round(2) : 0
        rows << [
          category_name,
          product,
          consumed_qty,
          wasted_qty,
          waste_rate
        ]
      end
    end
    rows
  end
end
