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

        params[:boms].each do |bom|
          component = Product.find_or_initialize_by(reference: bom[:reference])

          component.name = bom[:name] if bom[:name]
          component.quantity = bom[:quantity] if bom[:quantity]
          component.tag_name = bom[:tag_name] if bom[:tag_name]
          component.is_component = bom[:is_component] if bom[:is_component]
          component.is_final_product = bom[:is_final_product] if bom[:is_final_product]
          component.reference = bom[:reference] if bom[:reference]
          component.customer_reference = bom[:customer_reference] if bom[:customer_reference]
          component.code = bom[:code] if bom[:code]
          component.custom_fields = bom[:custom_fields] if bom[:custom_fields]
          component.is_semi_finished = bom[:is_semi_finished] if bom[:is_semi_finished]
          component.weight = bom[:weight] if bom[:weight]
          component.save! if component.changed?

          association = Association.find_or_initialize_by(final_product_id: @final_product.id, component_id: component.id)

          proportion = bom[:proportion] || bom[:total_proportion] / bom[:proportion_coefficient]
          association.proportion = proportion
          association.unit = bom[:unit] if bom[:unit]
          association.wastable = bom[:wastable] if bom[:wastable]
          association.variable_consumption = bom[:variable_consumption] if bom[:variable_consumption]
          association.scrapable = bom[:scrapable] if bom[:scrapable]
          association.flat = bom[:flat] if bom[:flat]
          association.non_conformity_consumable = bom[:non_conformity_consumable] if bom[:non_conformity_consumable]
          association.global_waste_consumable = bom[:global_waste_consumable] if bom[:global_waste_consumable]
          association.save! if association.changed?
        end
        if @final_product.save
          render json: @final_product.final_product_associations, status: :ok
        else
          render json: { errors: @final_product.errors }, status: :unprocessable_entity
        end
      end

      def update
        new_final_product = Product.smart_find(params[:final_product_ref]) if params[:final_product_ref]
        new_component = Product.smart_find(reference: params[:component_ref]) if params[:component_ref]

        @bom.final_product_id = new_final_product.id if new_final_product
        @bom.component_id = new_component.id if new_component
        if bom_params[:proportion_coefficient] && bom_params[:total_proportion] || bom_params[:proportion]
          proportion = bom_params[:proportion] || bom_params[:total_proportion] / bom_params[:proportion_coefficient]
          @bom.proportion = proportion
        end
        @bom.unit = bom_params[:unit] if bom_params[:unit]
        @bom.wastable = bom_params[:wastable] if bom_params[:wastable]
        @bom.variable_consumption = bom_params[:variable_consumption] if bom_params[:variable_consumption]
        @bom.scrapable = bom_params[:scrapable] if bom_params[:scrapable]
        @bom.flat = bom_params[:flat] if bom_params[:flat]
        @bom.non_conformity_consumable = bom_params[:non_conformity_consumable] if bom_params[:non_conformity_consumable]
        @bom.global_waste_consumable = bom_params[:global_waste_consumable] if bom_params[:global_waste_consumable]

        if @bom.save
          render json: { message: 'BoM updated successfully' }, status: :ok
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

      def bom_params
        product_params.permit(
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
