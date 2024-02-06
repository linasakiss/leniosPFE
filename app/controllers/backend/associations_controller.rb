module Backend
  class AssociationsController < BackendController
    before_action :set_association, only: %i[edit update destroy]
    before_action :set_paper_trail_whodunnit
    before_action :set_product, only: %i[deleted_associations history_association new]

    access_control do
      allow :administrator, only: %i[new edit create update destroy history_association deleted_associations deleted_association]
    end

    def user_for_paper_trail
      current_user.email
    end

    def deleted_associations
      product_id = params[:product_id].to_i
      @deleted_associations = PaperTrail::Version.where(item_type: 'Association', event: 'destroy').select { |v| v.reify.final_product_id == product_id }
      @associations = @deleted_associations.map(&:reify)
    end

    def deleted_association
      version = PaperTrail::Version.find(params[:version_id])
      @association = version.reify
      @versions = @association.versions
    end

    def history_association
      @association = Association.find(params[:id])
      @versions = @association.versions.reverse
    end

    def new
      @association = @product.final_product_associations.new
    end

    def edit
      @product = @association.component
    end

    def create
      return redirect_to products_navigator_path(association_params[:final_product_id], anchor: 'product-structure'), alert: t('.alert_product') if params[:product].blank?

      component = Product.find_or_create_by!(name: params[:product].strip)
      @association = Association.new(association_params)
      @association.component = component
      return redirect_to products_navigator_path(association_params[:final_product_id], anchor: 'product-structure'), alert: t('.alert_association_unlogical') if @association.unlogic_association?

      respond_to do |format|
        if @association.save
          format.html { return redirect_to_back(anchor: '#product-structure', fallback_location: products_navigator_path(@association.final_product), notice: t('.notice_product')) }
          format.json { render :show, status: :created, location: @association.final_product }
        else
          format.html { redirect_to products_navigator_path(@association.final_product), alert: t('.notice_product_alert') }
          format.json { render json: @association.errors, status: :unprocessable_entity }
        end
      end
    end

    def update
      return redirect_to products_navigator_path(association_params[:final_product_id], anchor: 'product-structure'), alert: t('.alert_association_unlogical') if @association.unlogic_association?

      respond_to do |format|
        if @association.update(association_params)
          format.html { redirect_to products_navigator_path(@association.final_product, anchor: 'product-structure'), notice: t('.association_updated') }
          format.json { render :show, status: :ok, location: @association.final_product }
        else
          format.html { render :edit }
          format.json { render json: @association.errors, status: :unprocessable_entity }
        end
      end
    end

    def destroy
      product = @association.final_product
      @association.destroy
      respond_to do |format|
        format.html { redirect_to_back(anchor: '#product-structure', fallback_location: products_navigator_path(product), notice: t('.association_destroyed')) }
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
      params.require(:association).permit(:component_id, :final_product_id, :sequence, :reference, :proportion, :unit, :wastable, :variable_consumption, :scrapable, :flat, :non_conformity_consumable, :global_waste_consumable)
    end
  end
end
