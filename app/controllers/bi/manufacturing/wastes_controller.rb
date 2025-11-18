module Bi
  module Manufacturing
    class WastesController < BiController
      def calculate_categories_components(params)
        categories_components_quantity_calculated = {}
        colors = {}
        categories_components_quantity = {}
        categories_components_waste = {}

        ProductCategory.where(raw_material: true).each do |category|
          colors[category.name] = category.color

          categories_components_quantity[category.name] = ConsumedArticle
                                                          .joins(product: :products_categories)
                                                          .where(products_categories: { product_category_uuid: category.uuid })
                                                          .filtred_params(params)
                                                          .group('products.name', 'products.id')
                                                          .sum(:quantity)

          categories_components_waste[category.name] = Waste
                                                       .joins(product: :products_categories)
                                                       .filtred_params(params)
                                                       .where(products_categories: { product_category_uuid: category.uuid })
                                                       .group('products.name')
                                                       .sum(:quantity)

          consumed_product_ids = ConsumedArticle
                                 .joins(product: :products_categories)
                                 .where(products_categories: { product_category_uuid: category.uuid })
                                 .filtred_params(params)
                                 .pluck('products.id').uniq

          productions = Production
                        .joins(:consumed_articles)
                        .where(consumed_articles: { product_id: consumed_product_ids })
                        .filtred_params(params)

          calculated_quantities = Hash.new(0)

          productions.each do |p|
            bom = p.bom || p.product&.default_bom
            bom&.associations&.each do |assoc|
              quantity = p.quantity.to_f * assoc.proportion.to_f
              calculated_quantities[assoc.component_id] += quantity
            end
          end
          categories_components_quantity_calculated[category.name] = calculated_quantities
        end

        {
          categories: ProductCategory.where(raw_material: true),
          categories_components_quantity: categories_components_quantity,
          categories_components_waste: categories_components_waste,
          categories_components_quantity_calculated: categories_components_quantity_calculated,
          colors: colors
        }
      end

      def index
        result = calculate_categories_components(params)
        @categories_components_quantity = result[:categories_components_quantity]
        @categories_components_waste = result[:categories_components_waste]
        @categories_components_quantity_calculated = result[:categories_components_quantity_calculated]
        @colors = result[:colors]
      end

      def generate_pdf
        result = calculate_categories_components(params)
        pdf = WastePdf.new(
          result[:categories],
          result[:categories_components_quantity],
          result[:categories_components_waste],
          params[:since_date].present? ? Date.parse(params[:since_date]) : nil,
          params[:till_date].present? ? Date.parse(params[:till_date]) : nil,
          result[:categories_components_quantity_calculated]
        )

        send_data pdf.render,
                  filename: "waste_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.pdf",
                  type: 'application/pdf',
                  disposition: 'inline'
      end

      def generate_xlsx
        result = calculate_categories_components(params)
        xlsx = WasteXlsx.new(
          result[:categories],
          result[:categories_components_quantity],
          result[:categories_components_waste],
          result[:categories_components_quantity_calculated]
        )
        send_data xlsx.generate,
                  filename: "waste_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.xlsx",
                  type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                  disposition: 'attachment'
      end
    end
  end
end
