module Backend
  class AssociationsController < BackendController
    before_action :set_association, only: %i[show edit update destroy]

    def index
      @associations = Association.all
    end

    def show; end

    def new
      @association = Association.new
    end

    def edit; end

    def create
      return redirect_to product_path(association_params[ :final_product_id]), alert: 'pas de produit sélectionné' if params[:product].blank?
      component = @current_company.products.find_or_create_by(name: params[:product])
      component.update(is_component: true)
      @association = Association.new(association_params)
      @association.component = component

      respond_to do |format|
        if @association.save
          format.html { redirect_to @association.final_product, notice: 'association crée avec succès.' }
          format.json { render :show, status: :created, location: @association.final_product }
        else
          format.html { redirect_to @association.final_product, alert: 'Oups. Il y a eu un probleme. Essayer encore.' }
          format.json { render json: @association.errors, status: :unprocessable_entity }
        end
      end
    end

    def update
      respond_to do |format|
        if @association.update(association_params)
          format.html { redirect_to @association.final_product, notice: 'association a été mis a jour' }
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
        format.html { redirect_to product, notice: 'association a été detruite avec succès' }
        format.json { head :no_content }
      end
    end

    private

    def set_association
      @association = Association.find(params[:id])
    end

    def association_params
      params.require(:association).permit(:component_id, :final_product_id, :proportion)
    end
  end
end
