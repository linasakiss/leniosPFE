module Backend
  class ProductCategoriesController < BackendController
    before_action :check_admin_permissions!
    before_action :set_product_category, only: %i[show edit update destroy]

    def index
      @product_categories = ProductCategory.includes(:picture_attachment).filtred_params(params).order(created_at: :asc).paginate(page: params[:page], per_page: 500)
    end

    def new
      @product_category = ProductCategory.new
    end

    def edit; end

    def create
      @product_category = ProductCategory.new(product_category_params)
      @product_category.name.strip if @product_category.name.present?
      @product_category.product_ids = params[:product_category][:product_ids] # Assurez-vous que cela est bien défini

      respond_to do |format|
        if @product_category.save
          format.html { redirect_to product_categories_path, notice: t('.notice') }
          format.json { render :show, status: :created, location: product_categories_path }
        else
          format.html { render :new }
          format.json { render json: @product_category.errors, status: :unprocessable_entity }
        end
      end
    end

    def update
      @product_category.name.strip if @product_category.name.present?
      @product_category.product_ids = params[:product_category][:product_ids] # Pour lier les produits mis à jour

      respond_to do |format|
        if @product_category.update(product_category_params)
          format.html { redirect_to product_categories_path, notice: t('.updated') }
          format.json { render :show, status: :ok, location: @product_category }
        else
          format.html { render :edit }
          format.json { render json: @product_category.errors, status: :unprocessable_entity }
        end
      end
    end

    def destroy
      @product_category.destroy
      respond_to do |format|
        format.html { redirect_to product_categories_url, notice: t('.destroyed') }
        format.json { head :no_content }
      end
    end

    private

    def set_product_category
      @product_category = ProductCategory.find(params[:id])
    end

    def product_category_params
      params.require(:product_category).permit(:name, :final_product, :picture, :raw_material, :color, product_ids: [])
    end
  end
end
