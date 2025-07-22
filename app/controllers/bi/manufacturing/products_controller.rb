module Bi
  module Manufacturing
    class ProductsController < BiController
      include BiHelper
      def index
        @productions = Production.joins(:product).where(products: { is_final_product: true }).filtred_params(params)
        @sub_productions = SubProduction.joins(:product).where(products: { is_final_product: true }).filtred_params(params)
        @productions_product_quantities = @productions.group('products.name', 'products.reference').sum(:quantity)
        @sub_productions_product_quantities = @sub_productions.group('products.name', 'products.reference').sum(:quantity)
        @product_quantities = @productions_product_quantities.merge(@sub_productions_product_quantities) { |_key, production_quantities, sub_production_quantities| production_quantities + sub_production_quantities }

        @productions_product_durations = @productions.group('products.name').sum(:duration)
        @sub_productions_duration = @sub_productions.each_with_object(Hash.new(0)) { |sub, acc| acc[sub.product.name] += sub.duration }
        @product_durations = @productions_product_durations.merge(@sub_productions_duration) { |_key, productions_duration, sub_productions_duration| productions_duration + sub_productions_duration }
        @product_quantities_percentage = hash_to_percentage(@product_quantities)
        @production_report_selected = Production.find_by(number: params[:number]) if params[:number].present?
        @productions_per_date = Production.all.filtred_params(params.except(:number))
        query_compared_period(true)
      end

      def semi_finished
        @productions = Production.joins(:product).where(products: { is_semi_finished: true }).filtred_params(params)
        @sub_productions = SubProduction.joins(:product).where(products: { is_semi_finished: true }).filtred_params(params)
        @productions_product_quantities = @productions.group('products.name', 'products.reference').sum(:quantity)
        @sub_productions_product_quantities = @sub_productions.group('products.name', 'products.reference').sum(:quantity)
        @product_quantities = @productions_product_quantities.merge(@sub_productions_product_quantities) { |_key, production_quantities, sub_production_quantities| production_quantities + sub_production_quantities }

        @productions_product_durations = @productions.group('products.name').sum(:duration)
        @sub_productions_duration = @sub_productions.each_with_object(Hash.new(0)) { |sub, acc| acc[sub.product.name] += sub.duration }
        @product_durations = @productions_product_durations.merge(@sub_productions_duration) { |_key, productions_duration, sub_productions_duration| productions_duration + sub_productions_duration }
        @product_quantities_percentage = hash_to_percentage(@product_quantities)
        query_compared_period(false)
      end

      def semi_finished_products_pdf
        @productions = Production.joins(:product).where(products: { is_semi_finished: true }).filtred_params(params)
        @sub_productions = SubProduction.joins(:product).where(products: { is_semi_finished: true }).filtred_params(params)
        @productions_product_quantities = @productions.group('products.name', 'products.reference').sum(:quantity)
        @sub_productions_product_quantities = @sub_productions.group('products.name', 'products.reference').sum(:quantity)
        @product_quantities = @productions_product_quantities.merge(@sub_productions_product_quantities) { |_key, production_quantities, sub_production_quantities| production_quantities + sub_production_quantities }

        @productions_product_durations = @productions.group('products.name').sum(:duration)
        @sub_productions_duration = @sub_productions.each_with_object(Hash.new(0)) { |sub, acc| acc[sub.product.name] += sub.duration }
        @product_durations = @productions_product_durations.merge(@sub_productions_duration) { |_key, productions_duration, sub_productions_duration| productions_duration + sub_productions_duration }
        @product_quantities_percentage = hash_to_percentage(@product_quantities)
        query_compared_period(false)

        since_date = params[:since]
        till_date = params[:till]

        pdf = SemiFinishedPdf.new(
          @product_quantities,
          @product_durations,
          @product_quantities_percentage,
          since_date,
          till_date
        )

        send_data pdf.render,
                  filename: "semi_finished_products_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.pdf",
                  type: 'application/pdf',
                  disposition: 'inline'
      end

      def semi_finished_products_xlsx
        productions = Production.joins(:product).where(products: { is_semi_finished: true }).filtred_params(params)
        sub_productions = SubProduction.joins(:product).where(products: { is_semi_finished: true }).filtred_params(params)
        productions_product_quantities = productions.group('products.name', 'products.reference').sum(:quantity)
        sub_productions_product_quantities = sub_productions.group('products.name', 'products.reference').sum(:quantity)
        product_quantities = productions_product_quantities.merge(sub_productions_product_quantities) { |_key, production_quantities, sub_production_quantities| production_quantities + sub_production_quantities }

        productions_product_durations = productions.group('products.name').sum(:duration)
        sub_productions_duration = sub_productions.each_with_object(Hash.new(0)) { |sub, acc| acc[sub.product.name] += sub.duration }
        product_durations = productions_product_durations.merge(sub_productions_duration) { |_key, prod_duration, subprod_duration| prod_duration + subprod_duration }
        product_quantities_percentage = hash_to_percentage(product_quantities)

        since_date = params[:since]
        till_date = params[:till]

        xlsx = SemiFinishedXlsx.new(
          product_quantities,
          product_durations,
          product_quantities_percentage,
          since_date,
          till_date
        )

        send_data xlsx.generate,
                  filename: "semi_finished_products_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.xlsx",
                  type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                  disposition: 'attachment'
      end

      def productions
        if params[:product_name]
          product = Product.find_by(name: params[:product_name])
          @sub_productions = SubProduction.joins(:product).where(products: { is_final_product: true }, product: product) if params[:final_product]
          @sub_productions = SubProduction.joins(:product).where(products: { is_semi_finished: true }, product: product) if params[:semi_finished]
        end
        @productions = Production.joins(:product).where(products: { is_semi_finished: true }).filtred_params(params) if params[:semi_finished]
        @productions = Production.joins(:product).where(products: { is_final_product: true }).filtred_params(params) if params[:final_product]
      end

      def finished_products_pdf
        productions = Production.joins(:product).where(products: { is_final_product: true }).filtred_params(params)
        sub_productions = SubProduction.joins(:product).where(products: { is_final_product: true }).filtred_params(params)
        productions_product_quantities = productions.group('products.name', 'products.reference').sum(:quantity)
        sub_productions_product_quantities = sub_productions.group('products.name', 'products.reference').sum(:quantity)
        product_quantities = productions_product_quantities.merge(sub_productions_product_quantities) { |_key, production_quantities, sub_production_quantities| production_quantities + sub_production_quantities }

        productions_product_durations = productions.group('products.name').sum(:duration)
        sum_sub_productions_duration = sub_productions.each_with_object(Hash.new(0)) { |sub, acc| acc[sub.product.name] += sub.duration }
        product_durations = productions_product_durations.merge(sum_sub_productions_duration) { |_key, productions_duration, sub_productions_duration| productions_duration + sub_productions_duration }
        product_quantities_percentage = hash_to_percentage(product_quantities)

        since_date = params[:since].present? ? params[:since].to_date : nil
        till_date  = params[:till].present?  ? params[:till].to_date  : nil

        pdf = FinishedProductsPdf.new(
          current_company,
          product_quantities,
          product_durations,
          product_quantities_percentage,
          since_date,
          till_date
        )

        send_data pdf.render,
                  filename: "finished_products_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.pdf",
                  type: 'application/pdf',
                  disposition: 'inline'
      end

      def finished_products_xlsx
        productions = Production.joins(:product).where(products: { is_final_product: true }).filtred_params(params)
        sub_productions = SubProduction.joins(:product).where(products: { is_final_product: true }).filtred_params(params)

        productions_product_quantities = productions.group('products.name', 'products.reference').sum(:quantity)
        sub_productions_product_quantities = sub_productions.group('products.name', 'products.reference').sum(:quantity)
        product_quantities = productions_product_quantities.merge(sub_productions_product_quantities) { |_key, a, b| a + b }

        productions_product_durations = productions.group('products.name').sum(:duration)
        sub_productions_duration = sub_productions.each_with_object(Hash.new(0)) { |sub, acc| acc[sub.product.name] += sub.duration }
        product_durations = productions_product_durations.merge(sub_productions_duration) { |_key, a, b| a + b }

        product_quantities_percentage = hash_to_percentage(product_quantities)

        total_qty = product_quantities.values.sum
        total_duration = product_durations.values.sum

        xlsx = FinishedProductsXlsx.new(
          data: {
            product_quantities: product_quantities,
            product_durations: product_durations,
            product_quantities_percentage: product_quantities_percentage
          },
          period: {
            since: params[:since],
            till: params[:till]
          },
          totals: {
            qty: total_qty,
            duration: total_duration
          }
        )

        send_data xlsx.generate,
                  filename: "finished_products_report_#{Time.zone.now.strftime('%Y%m%d%H%M%S')}.xlsx",
                  type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
                  disposition: 'attachment'
      end

      private

      def query_compared_period(is_final_product)
        @compared_product_quantities = {}
        @compared_product_durations = {}
        @compared_quantities_percentage = {}

        return if params[:compared_since].blank? || params[:compared_till].blank?

        @productions = Production.joins(:product)
        @productions = is_final_product == true ? @productions.where(products: { is_final_product: true }) : @productions.where(products: { is_semi_finished: true })
        @productions = @productions.filtred_params(compared_params)

        @compared_product_quantities = @productions.group('products.name').sum(:quantity)
        @compared_product_durations = @productions.group('products.name').sum(:duration)
        @compared_quantities_percentage = hash_to_percentage(@compared_product_quantities)
      end

      def compared_params
        @compared_params ||= params.merge(since: params[:compared_since], till: params[:compared_till])
      end
    end
  end
end
