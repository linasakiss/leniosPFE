module Backend
  class ProductsController < BackendController
    before_action :set_product, only: %i[show edit update destroy price_history]

    def index
      @products = @current_company.products.filtred_params(params).order(quantity: :desc).paginate(:page => params[:page], per_page: 50)
    end

    def show
      @association = Association.new
      @production = @product.productions.new
    end

    def new
      @product = @current_company.products.new
    end

    def edit; end

    def create
      @product = @current_company.products.new(product_params)
      respond_to do |format|
        if @product.save
          format.html { redirect_to @product, notice: 'Le produit a été créé avec succès' }
          format.json { render :show, status: :created, location: @product }
        else
          format.html { render :new }
          format.json { render json: @product.errors, status: :unprocessable_entity }
        end
      end
    end

    def create_warehouse_product
      warehouse = Warehouse.find(params[:id])
      product = @current_company.products.new(product_params)
      if product.save
        warehouse.products << product
        redirect_to warehouse, notice: "l'article a été ajouté a l'entrepot #{warehouse.name}"
      else
        return redirect_to(warehouse, alert: 'Erreur Produit vide Non Ajouté')
      end
    end

    def update
      respond_to do |format|
        if @product.update(product_params)
          format.html { redirect_to @product, notice: 'Le produit a été mis a jour avec succès.' }
          format.json { render :show, status: :ok, location: @product }
        else
          format.html { render :edit }
          format.json { render json: @product.errors, status: :unprocessable_entity }
        end
      end
    end

    def destroy
      @product.destroy
      respond_to do |format|
        format.html { redirect_to products_url, notice: 'Le produit a été détruit avec succès' }
        format.json { head :no_content }
      end
    end

    def price_history; end

    private

    def set_product
      @product = @current_company.products.find(params[:id])
    end

    def product_params
      params.require(:product).permit(:name, :quantity, :is_component, :tag_name, :is_final_product)
    end
  end
end
