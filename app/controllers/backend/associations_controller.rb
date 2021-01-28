module Backend
  class AssociationsController < BackendController
    before_action :set_association, only: %i[show edit update destroy]

    access_control do
      allow logged_in, only: %i[index show]
      allow :administrator, only: %i[new edit create update destroy]
    end

    def index
      @associations = Association.all
    end

    def show; end

    def new
      @association = Association.new
      @product = Product.find(params[:product_id]) if params[:product_id]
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
          component.update(is_component: true)
          @association.final_product.update(is_semi_finished: true, is_component: false) unless @association.final_product.is_final_product
          format.html { return redirect_to_back(anchor: '#product-structures', fallback_location: products_navigator_path(@association.final_product), notice: t('.notice_product')) }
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
        format.html { redirect_to_back(anchor: '#product-structures', fallback_location: products_navigator_path(product), notice: t('.association_destroyed')) }
        format.json { head :no_content }
      end
    end

    private

    def set_association
      @association = Association.find(params[:id])
    end

    def association_params
      params.require(:association).permit(:component_id, :final_product_id, :proportion, :unit, :wastable)
    end
  end
end
