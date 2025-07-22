module Bi
  module Manufacturing
    class ProductCategoriesController < BiController
      def index
        @categories_products = ProductCategory.where(final_product: true).order(:sort)
        @categories_products_quantity = {}
        @categories_products_duration = {}
        @categories_products_labor_time = {}
        @categories_products_defective_quantity = {}
        @categories_products_defective_weight = {}
        @categories_products_non_conformity_rate = {}

        @colors = {}
        @categories_products.each do |category|
          products_ids = category.products.pluck(:id)
          productions = Production.joins(:product).filtred_params(params).where(product_id: products_ids)

          quantity_by_product = productions.group('products.name').sum(:quantity)
          defective_quantity_by_product = productions.group('products.name').sum(:defective_quantity)

          @categories_products_quantity[category.name] = quantity_by_product
          @categories_products_defective_quantity[category.name] = defective_quantity_by_product

          @categories_products_non_conformity_rate[category.name] = {}
          quantity_by_product.each do |product_name, quantity|
            defective = defective_quantity_by_product[product_name] || 0
            rate = quantity.positive? ? (defective.to_f / quantity) * 100 : 0
            @categories_products_non_conformity_rate[category.name][product_name] = rate.round(2)
          end

          @colors[category.name] = category.color
        end
        query_compared_period
      end

      def generate_pdf
        categories_products = ProductCategory.where(final_product: true).order(:sort)
        categories_products_quantity = {}
        categories_products_defective_quantity = {}
        categories_products_non_conformity_rate = {}
        colors = {}

        categories_products.each do |category|
          products_ids = category.products.pluck(:id)
          productions = Production.joins(:product).filtred_params(params).where(product_id: products_ids)

          quantity_by_product = productions.group('products.name').sum(:quantity)
          defective_quantity_by_product = productions.group('products.name').sum(:defective_quantity)

          categories_products_quantity[category.name] = quantity_by_product
          categories_products_defective_quantity[category.name] = defective_quantity_by_product

          categories_products_non_conformity_rate[category.name] = {}
          quantity_by_product.each do |product_name, quantity|
            defective = defective_quantity_by_product[product_name] || 0
            rate = quantity.positive? ? (defective.to_f / quantity) * 100 : 0
            categories_products_non_conformity_rate[category.name][product_name] = rate.round(2)
          end

          colors[category.name] = category.color
        end

        since_date = params[:since_date].present? ? Date.parse(params[:since_date]) : nil
        till_date = params[:till_date].present? ? Date.parse(params[:till_date]) : nil
        pdf = CategoriesProductsPdf.new(
          categories_products,
          categories_products_quantity,
          categories_products_defective_quantity,
          categories_products_non_conformity_rate,
          since_date,
          till_date
        )

        send_data pdf.render,
                  filename: "products_by_category_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.pdf",
                  type: 'application/pdf',
                  disposition: 'inline' # 'attachment' to force download, 'inline' to open in browser
      end

      def generate_xlsx
        categories_products = ProductCategory.where(final_product: true).order(:sort)
        categories_products_quantity = {}
        categories_products_defective_quantity = {}
        categories_products_non_conformity_rate = {}
        colors = {}

        categories_products.each do |category|
          products_ids = category.products.pluck(:id)
          productions = Production.joins(:product).filtred_params(params).where(product_id: products_ids)

          quantity_by_product = productions.group('products.name').sum(:quantity)
          defective_quantity_by_product = productions.group('products.name').sum(:defective_quantity)

          categories_products_quantity[category.name] = quantity_by_product
          categories_products_defective_quantity[category.name] = defective_quantity_by_product

          categories_products_non_conformity_rate[category.name] = {}
          quantity_by_product.each do |product_name, quantity|
            defective = defective_quantity_by_product[product_name] || 0
            rate = quantity.positive? ? (defective.to_f / quantity) * 100 : 0
            categories_products_non_conformity_rate[category.name][product_name] = rate.round(2)
          end

          colors[category.name] = category.color
        end

        since_date = params[:since_date].present? ? Date.parse(params[:since_date]) : nil
        till_date = params[:till_date].present? ? Date.parse(params[:till_date]) : nil
        xlsx = CategoriesProductsXlsx.new(
          categories_products,
          categories_products_quantity,
          categories_products_defective_quantity,
          categories_products_non_conformity_rate,
          since_date,
          till_date
        )

        send_data xlsx.generate,
                  filename: "products_by_category_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.xlsx",
                  type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                  disposition: 'attachment'
      end

      private

      def query_compared_period
        @compared_categories_products_quantity = {}
        @compared_categories_products_duration = {}
        @compared_categories_products_labor_time = {}
        @compared_categories_products_defective_quantity = {}
        @compared_categories_products_defective_weight = {}
        @compared_categories_products_non_conformity_rate = {}

        return if params[:compared_since].blank? || params[:compared_till].blank?

        @categories_products.each do |category|
          products_ids = category.products.pluck(:id)
          productions = Production.joins(:product).filtred_params(compared_params).where(product_id: products_ids)

          quantity_by_product = productions.group('products.name').sum(:quantity)
          defective_quantity_by_product = productions.group('products.name').sum(:defective_quantity)

          @compared_categories_products_quantity[category.name] = quantity_by_product
          @compared_categories_products_defective_quantity[category.name] = defective_quantity_by_product

          @compared_categories_products_non_conformity_rate[category.name] = {}
          quantity_by_product.each do |product_name, quantity|
            defective = defective_quantity_by_product[product_name] || 0
            rate = quantity.positive? ? (defective.to_f / quantity) * 100 : 0
            @compared_categories_products_non_conformity_rate[category.name][product_name] = rate.round(2)
          end
        end
      end

      def compared_params
        @compared_params ||= params.merge(since: params[:compared_since], till: params[:compared_till])
      end
    end
  end
end
