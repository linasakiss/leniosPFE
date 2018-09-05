module Manufacturing
  class ProductionsController < ManufacturingController
    before_action :find_production, only: [:show, :edit, :update, :destroy]

    def index
      @productions = @current_company.productions.all
    end

    def show; end

    def new
      @production = @current_company.productions.new
      @production.order_id = params[:order_id] if params[:order_id]
    end

    def edit; end

    def create
      @production = @current_company.productions.new(production_params)
      if params[:product_name].present?
        product = @current_company.products.find_by(name: params[:product_name])
        @production.errors.add(:product, :blank, message: 'Article introuvable')
        return render :new, alert: "L'article choisit n'a pas été trouvé. Veuillez tout d'abbord l'ajouter au système" if product.blank?
        @production.product = product
      end
      if @production.save
        if params[:date].nil?
          @production.date = Time.now
        end
        redirect_to productions_path, notice: 'Production créée avec succès'
      else
        render :new, alert: 'une erreur s\'est produite'
      end
    end

    def update
      if @production.update(production_params)
        redirect_to @production, notice: 'Production mis a jour'
      else
        render 'edit', alert: 'une erreur s\'est produite'
      end
    end

    def destroy
      if @production.destroy
        redirect_to productions_path, notice: 'Production supprimée avec succès'
      else
        redirect_to @production, alert: 'une erreur s\'est produite'
      end
    end

    private

    def find_production
      @production = @current_company.productions.find(params[:id])
    end

    def production_params
      params.require(:production).permit(:quantity, :duration, :product_id, :user_id, :company_id, :order_id, :machine_id, :date)
    end
  end
end
