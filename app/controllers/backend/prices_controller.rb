module Backend
    class PricesController < BackendController
        before_action :set_product, except: %i[index]
        before_action :set_price, only: %i[show edit update destroy]

        def index
            @prices = Price.filtred_params(params).order(created_at: :desc)
        end

        def show; end

        def new
            @price = @product.prices.new
        end

        def edit; end

        def create
            last_price = @product.prices.first
            @price = @product.prices.new(price_params)
            product = @product.final_products.any? ? @product.final_products.first : @product
            respond_to do |format|
                if @price.save
                    last_price.update(archived: true) if last_price.present?
                    format.html { redirect_to product, notice: 'Price was successfully updated.' }
                    format.json { render :show, status: :created, location: @product }
                else
                    format.html { render :new }
                    format.json { render json: @price.errors, status: :unprocessable_entity }
                end
            end
        end

        def update
            respond_to do |format|
                if @price.update(price_params)
                    format.html { redirect_to @product, notice: 'Price was successfully updated.' }
                    format.json { render :show, status: :ok, location: @product }
                else
                    format.html { render :edit }
                    format.json { render json: @price.errors, status: :unprocessable_entity }
                end
            end
        end

        def destroy
            @price.destroy
            respond_to do |format|
                format.html { redirect_to @product, notice: 'price was successfully destroyed.' }
                format.json { head :no_content }
            end
        end

        private

        def set_product
            @product = Product.find(params[:product_id])
        end

        def set_price
            @price = @product.prices.find(params[:id])
        end

        def price_params
            params.require(:price).permit(:buy_price, :sell_price, :product_id)
        end
    end
end
