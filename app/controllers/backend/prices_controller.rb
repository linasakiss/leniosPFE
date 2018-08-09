module Backend
  class PricesController < BackendController
    before_action :set_product
    before_action :set_price, only: %i[destroy]

    def new
      @price = @product.prices.new
    end

    def create
      @price = @product.prices.new(price_params)
      product = @product.final_products.any? ? @product.final_products.first : @product
      respond_to do |format|
        if @price.save
          @product.prices.create(price_type: 'sell', amount: @product.sell_price) if price_params[:price_type] == 'buy'
          @product.prices.create(price_type: 'buy', amount: @product.buy_price) if price_params[:price_type] == 'sell'
          format.html { redirect_to product, notice: 'Price was successfully updated.' }
          format.json { render :show, status: :created, location: @product }
        else
          format.html { render :new }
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
      params.require(:price).permit(:amount, :price_type, :product_id)
    end
  end
end
