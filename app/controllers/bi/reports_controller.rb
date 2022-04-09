module Bi
  class ReportsController < BiController
    def productions_per_user
      @productions_per_user = User.produced_quantity_per_user(@current_company, params)

      render partial: 'productions_per_user'
    end

    def productions_per_machine
      @productions_per_machine = Machine.where.not(id: @current_company.reports_excluded_machine_ids.map(&:to_i)).each_with_object({}) do |machine, hash|
        hash[machine.name] = machine.productions.filtred_params(params).sum(:quantity)
      end

      render partial: 'productions_per_machine'
    end

    def productions_per_family
      @productions_per_family = ProductCategory.where(final_product: true).where.not(id: @current_company.reports_excluded_product_category_ids.map(&:to_i)).each_with_object({}) do |product_category, hash|
        hash[product_category.name] = Production.where(product_id: product_category.products.pluck(:id)).filtred_params(params).sum(:quantity)
      end

      render partial: 'productions_per_family'
    end
  end
end
