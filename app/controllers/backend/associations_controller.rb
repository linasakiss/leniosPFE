module Backend
  class AssociationsController < BackendController
    before_action :set_association, only: %i[edit update destroy]
    before_action :set_paper_trail_whodunnit
    before_action :set_product, only: %i[deleted_associations history_association new]
    before_action :decorate_association, only: %i[edit update]

    access_control do
      allow :administrator, only: %i[new edit create update destroy history_association deleted_associations deleted_association]
    end

    def user_for_paper_trail
      current_user.email
    end

    def deleted_associations
      product_id = params[:product_id].to_i
      bom_id = params[:bom_id].to_i
      @deleted_associations = PaperTrail::Version.where(item_type: 'Association', event: 'destroy').select { |v| v.reify.final_product_id == product_id && v.reify.bom_id == bom_id }
      @associations = @deleted_associations.map(&:reify)
    end

    def deleted_association
      version = PaperTrail::Version.find(params[:version_id])
      @association = version.reify
      @versions = @association.versions.includes(:item)
    end

    def history_association
      @association = Association.find(params[:id])
      @versions = @association.versions.includes(:item).reverse
    end

    def new
      @bom = Bom.find(params[:bom_id]) if params[:bom_id]
      @association = CustomPropertyDecorator.new(Association.new)
      @operations = @bom.operations.production_operations.order(:step, :id)
    end

    def edit
      @product = @association.component
      @bom = @association.bom
      @operations = @bom.operations.production_operations.order(:step, :id)
    end

    def create
      return redirect_to products_navigator_path(association_params[:final_product_id], anchor: 'product-structure'), alert: t('.alert_product') if params[:product].blank?

      component = Product.find_or_create_by!(name: params[:product].strip)
      component.update!(unit: association_params[:unit])
      @association = CustomPropertyDecorator.new(Association.new)
      @association.assign_attributes(association_params)
      @association.component = component
      return redirect_to products_navigator_path(association_params[:final_product_id], bom_id: @association.bom.id, anchor: 'product-structure'), alert: t('.alert_association_unlogical') if @association.unlogic_association?

      respond_to do |format|
        if @association.save
          format.html { redirect_to products_navigator_path(params[:association][:parent_product_id], bom_id: params[:association][:parent_bom_id]), notice: t('.notice_product') }
          format.json { render :show, status: :created, location: @association.final_product }
        else
          format.html { redirect_to products_navigator_path(@association.final_product), alert: t('.notice_product_alert') }
          format.json { render json: @association.errors, status: :unprocessable_entity }
        end
      end
    end

    def update
      return redirect_to products_navigator_path(association_params[:final_product_id]), alert: t('.alert_association_unlogical') if @association.unlogic_association?

      respond_to do |format|
        if @association.update(association_params)
          format.html { redirect_to products_navigator_path(params[:association][:parent_product_id], bom_id: params[:association][:parent_bom_id]), notice: t('.association_updated') }
          format.json { render :show, status: :ok, location: @association.final_product }
        else
          @bom = @association.bom
          format.html { redirect_to products_navigator_path(@association.final_product, bom_id: @association.bom.id, anchor: 'product-structure'), alert: t('.notice_product_alert') }
          format.json { render json: @association.errors, status: :unprocessable_entity }
        end
      end
    end

    def destroy
      @association.destroy
      respond_to do |format|
        format.html { redirect_to products_navigator_path(params[:parent_product_id], bom_id: params[:parent_bom_id]) }
        format.json { head :no_content }
      end
    end

    private

    def set_product
      @product = Product.find(params[:product_id])
    end

    def set_association
      @association = Association.find(params[:id])
    end

    def association_params
      params.require(:association).permit(:component_id, :final_product_id, :bom_id, :proportion, :unit, :wastable, :variable_consumption, :scrapable, :flat, :non_conformity_consumable, :global_waste_consumable, :tolerance, :order, :reusable, :operation_id, *custom_properties)
    end

    def decorate_association
      @association = CustomPropertyDecorator.new(@association)
    end

    def custom_properties
      CustomProperty.where(related_model: 'Association').pluck(:internal_name)
    end
  end
end
