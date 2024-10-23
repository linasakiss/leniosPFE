module Backend
  class PackagingsController < BackendController
    before_action :find_product, only: %i[show new create edit index destroy]
    before_action :find_packaging, only: %i[show edit update destroy destroy_properties]
    def index
      @packagings = Packaging.all
    end

    def show; end

    def new
      @packaging = @product.packagings.new
    end

    def create
      @packaging = @product.packagings.build(packaging_params)

      if @packaging.save
        redirect_to products_navigator_path(@packaging.product, anchor: 'packaging-panel'), notice: t('.notice')
      else
        render :new, status: :unprocessable_entity
      end
    end

    def destroy
      @production = Production.where(packaging: @packaging)
      if @production.any?
        respond_to do |format|
          format.html { redirect_to product_packagings_path, alert: t('.production_error') }
        end
      elsif @packaging.destroy
        redirect_to product_packagings_path(@packaging.product), notice: t('.notice')
      end
    end

    def edit; end

    def update
      path = packaging_params[:properties].present? ? products_navigator_path(@packaging.product, anchor: 'packaging-panel') : product_packaging_path(product_id: @packaging.product.id, id: @packaging)

      if @packaging.update(packaging_params)
        redirect_to path, notice: t('.notice')
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy_properties
      properties = @packaging.properties
      @packaging.update(properties: properties.without(params[:properties]))
      redirect_to products_navigator_path(@packaging.product, anchor: 'packaging-panel'), notice: t('.product_updated')
    end

    def packaging_params
      params.require(:packaging).permit(:name, :packaging_type, :product_id, :quantity, properties: {})
    end

    private

    def find_packaging
      @packaging = Packaging.find(params[:id])
    end

    def find_product
      @product = Product.find(params[:product_id])
    end
  end
end
