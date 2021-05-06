module Bi
  module Manufacturing
    class WastesController < BiController
      def index
        @categories_components_quantity = {}
        @categories_components_waste = {}
        @colors = {}
        ProductCategory.where(raw_material: true).each do |category|
          @categories_components_quantity[category.name] = {}
          @categories_components_waste[category.name] = {}
          Production.joins(:product).filtred_params(params).group(:product).sum(:quantity).each do |product, quantity|
            product.final_product_associations.includes(component: :product_category).where(product_categories: { id: category.id }).each do |association|
              @categories_components_quantity[category.name][association.component.name] = 0 if @categories_components_quantity[category.name][association.component.name].blank?
              @categories_components_quantity[category.name][association.component.name] += quantity * association.proportion
            end
          end
          @categories_components_waste[category.name] = Waste.joins(product: :product_category).filtred_params(params).where(product_categories: { id: category.id }).group('products.name').sum(:quantity)
          @colors[category.name] = category.color
        end
      end
    end
  end
end
