class CategoriesProductsXlsx
  include SpreadsheetArchitect

  def initialize(categories_products, categories_products_quantity, categories_products_defective_quantity, categories_products_non_conformity_rate, since_date, till_date)
    @categories_products = categories_products
    @categories_products_quantity = categories_products_quantity
    @categories_products_defective_quantity = categories_products_defective_quantity
    @categories_products_non_conformity_rate = categories_products_non_conformity_rate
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
      'Category',
      'Product',
      'Quantity',
      'Defective Quantity',
      'Non-Conformity Rate (%)'
    ]
  end

  def data
    rows = []
    @categories_products.each do |category|
      product_quantities = @categories_products_quantity[category.name]
      defective_quantities = @categories_products_defective_quantity[category.name]
      non_conformity_rates = @categories_products_non_conformity_rate[category.name]
      next unless product_quantities.present? && product_quantities.any?

      product_quantities.each do |product_name, quantity|
        defective_q = defective_quantities[product_name] || 0
        non_conformity_r = non_conformity_rates[product_name] || 0
        rows << [
          category.name,
          product_name,
          quantity.round(0),
          defective_q.round(2),
          non_conformity_r.round(2)
        ]
      end
    end
    rows
  end
end
