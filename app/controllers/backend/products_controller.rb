module Backend
    class ProductsController < BackendController
        before_action :set_product, only: %i[show edit update destroy]

        def index
            @products = Product.filtred_params(params).order(id: :asc)
        end

        def show
            @association = Association.new
        end

        def new
            @product = Product.new
        end

        def edit; end

        def create
            @product = Product.new(product_params)
            respond_to do |format|
                if @product.save
                    format.html { redirect_to @product, notice: 'Product was successfully created.' }
                    format.json { render :show, status: :created, location: @product }
                else
                    format.html { render :new }
                    format.json { render json: @product.errors, status: :unprocessable_entity }
                end
            end
        end

        def update
            respond_to do |format|
                if @product.update(product_params)
                    format.html { redirect_to @product, notice: 'Product was successfully updated.' }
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
                format.html { redirect_to products_url, notice: 'Product was successfully destroyed.' }
                format.json { head :no_content }
            end
        end

        private

        def set_product
            @product = Product.find(params[:id])
        end

        def product_params
<<<<<<< HEAD
            params.require(:product).permit(:name, :quantity, :tag_name, :is_component)
=======
            params.require(:product).permit(:name, :quantity, :is_component, :tag_name)
>>>>>>> BEP-1_product_show_styling
        end
    end
end
