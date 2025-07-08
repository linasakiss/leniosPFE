module Bi
  module Manufacturing
    class WastesController < BiController
      def index
        @categories_components_quantity = {}
        @categories_components_waste = {}
        @colors = {}
        ProductCategory.where(raw_material: true).each do |category|
          @categories_components_quantity[category.name] = ConsumedArticle.joins(product: :products_categories).where(products_categories: { product_category_uuid: category.uuid }).filtred_params(params).group('products.name').sum(:quantity)
          @categories_components_waste[category.name] = Waste.joins(product: :products_categories).filtred_params(params).where(products_categories: { product_category_uuid: category.uuid }).group('products.name').sum(:quantity)
          @colors[category.name] = category.color
        end
      end

      def generate_pdf
        categories_components_quantity = {}
        categories_components_waste = {}
        colors = {}
        categories = ProductCategory.where(raw_material: true)
        categories.each do |category|
          categories_components_quantity[category.name] = ConsumedArticle.joins(product: :products_categories).where(products_categories: { product_category_uuid: category.uuid }).filtred_params(params).group('products.name').sum(:quantity)
          categories_components_waste[category.name] = Waste.joins(product: :products_categories).filtred_params(params).where(products_categories: { product_category_uuid: category.uuid }).group('products.name').sum(:quantity)
          colors[category.name] = category.color
        end

        since_date = params[:since_date].present? ? Date.parse(params[:since_date]) : nil
        till_date = params[:till_date].present? ? Date.parse(params[:till_date]) : nil
        pdf = WastePdf.new(
          categories,
          categories_components_quantity,
          categories_components_waste,
          since_date,
          till_date
        )

        send_data pdf.render,
                  filename: "waste_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.pdf",
                  type: 'application/pdf',
                  disposition: 'inline'
      end

      def generate_xlsx
        categories_components_quantity = {}
        categories_components_waste = {}
        categories = ProductCategory.where(raw_material: true)
        categories.each do |category|
          categories_components_quantity[category.name] = ConsumedArticle.joins(product: :products_categories).where(products_categories: { product_category_uuid: category.uuid }).filtred_params(params).group('products.name').sum(:quantity)
          categories_components_waste[category.name] = Waste.joins(product: :products_categories).filtred_params(params).where(products_categories: { product_category_uuid: category.uuid }).group('products.name').sum(:quantity)
        end

        xlsx = WasteXlsx.new(categories, categories_components_quantity, categories_components_waste)
        send_data xlsx.generate,
                  filename: "waste_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.xlsx",
                  type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                  disposition: 'attachment'
      end
    end
  end
end
