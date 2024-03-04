module Api
  module V1
    class BomsController < ApiController
      before_action :set_final_product
      before_action :set_bom, only: %i[show update]

      def index
        boms = @final_product.final_product_associations
        render json: boms, status: :ok
      end

      def create
        @final_product.assign_attributes(product_params)
        @final_product.save! if @final_product.changed?
        bom = @final_product.boms.find_or_initialize_by(reference: bom_params[:bom_ref])
        bom.name = bom_params[:bom_name]
        params[:bom][:associations].each do |association|
          component = Product.find_or_initialize_by(reference: association[:reference])

          component.name = association[:name] if association[:name]
          component.quantity = association[:quantity] if association[:quantity]
          component.tag_name = association[:tag_name] if association[:tag_name]
          component.is_component = association[:is_component] if association[:is_component]
          component.is_final_product = association[:is_final_product] if association[:is_final_product]
          component.reference = association[:reference] if association[:reference]
          component.customer_reference = association[:customer_reference] if association[:customer_reference]
          component.code = association[:code] if association[:code]
          component.custom_fields = association[:custom_fields] if association[:custom_fields]
          component.is_semi_finished = association[:is_semi_finished] if association[:is_semi_finished]
          component.weight = association[:weight] if association[:weight]
          component.save! if component.changed?

          new_association = bom.associations.find_or_initialize_by(final_product_id: @final_product.id, component_id: component.id)

          proportion = association[:proportion] || association[:total_proportion] / association[:proportion_coefficient]
          new_association.proportion = proportion
          new_association.unit = association[:unit] if association[:unit]
          new_association.wastable = association[:wastable] if association[:wastable]
          new_association.variable_consumption = association[:variable_consumption] if association[:variable_consumption]
          new_association.scrapable = association[:scrapable] if association[:scrapable]
          new_association.flat = association[:flat] if association[:flat]
          new_association.non_conformity_consumable = association[:non_conformity_consumable] if association[:non_conformity_consumable]
          new_association.global_waste_consumable = association[:global_waste_consumable] if association[:global_waste_consumable]
          new_association.save! if new_association.changed?
        end

        if @final_product.save
          render json: @final_product.final_product_associations, status: :ok
        else
          render json: { errors: @final_product.errors }, status: :unprocessable_entity
        end
      end

      def update
        new_final_product = Product.smart_find(params[:product_id]) if params[:product_id]
        new_component = Product.smart_find(params[:id]) if params[:id]
        @bom.final_product_id = new_final_product.id if new_final_product
        @bom.component_id = new_component.id if new_component
        if association_params[:proportion_coefficient] && association_params[:total_proportion] || association_params[:proportion]
          proportion = association_params[:proportion] || association_params[:total_proportion] / association_params[:proportion_coefficient]
          @bom.proportion = proportion
        end
        @bom.unit = association_params[:unit] if association_params[:unit]
        @bom.wastable = association_params[:wastable] if association_params[:wastable]
        @bom.variable_consumption = association_params[:variable_consumption] if association_params[:variable_consumption]
        @bom.scrapable = association_params[:scrapable] if association_params[:scrapable]
        @bom.flat = association_params[:flat] if association_params[:flat]
        @bom.non_conformity_consumable = association_params[:non_conformity_consumable] if association_params[:non_conformity_consumable]
        @bom.global_waste_consumable = association_params[:global_waste_consumable] if association_params[:global_waste_consumable]

        if @bom.save
          render json: @bom, status: :ok
        else
          render json: { errors: @bom.errors }, status: :unprocessable_entity
        end
      end

      def show
        render json: @bom, status: :ok
      end

      private

      def product_params
        params.permit(
          :name,
          :quantity,
          :tag_name,
          :is_component,
          :is_final_product,
          :reference,
          :code,
          :is_semi_finished,
          :custom_fields,
          :weight
        )
      end

      def association_params
        params.permit(
          :component_ref,
          :final_product_ref,
          :proportion,
          :unit,
          :wastable,
          :variable_consumption,
          :scrapable,
          :flat,
          :non_conformity_consumable,
          :global_waste_consumable
        )
      end

      def bom_params
        params.require(:bom).permit(:bom_ref, :bom_name)
      end

      def set_final_product
        @final_product = Product.smart_find(params[:product_id])
        return render_not_found('Final Product') if @final_product.nil?
      end

      def set_bom
        component = Product.find_by(reference: params[:id])
        return render_not_found('Component') if component.nil?

        @bom = Association.find_by(final_product_id: @final_product.id, component_id: component.id)
        return render_not_found('BoM') if @bom.nil?
      end

      def render_not_found(resource)
        error_info = { error: "#{resource}-not-found" }
        render json: error_info.to_json, status: :not_found
      end
    end
  end
end
