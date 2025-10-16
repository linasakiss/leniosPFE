module Backend
  class PricesController < BackendController
    before_action :check_admin_permissions!
    before_action :set_product
    before_action :set_price, only: %i[destroy]

    def new
      @price = @product.prices.new
    end

    def new_buy
      @price = @product.prices.new
    end

    def create
      @price = @product.prices.new(price_params)
      respond_to do |format|
        if @price.save
          @product.prices.create(price_type: 1, amount: @product.sell_price || 0) if price_params[:price_type] == '0'
          @product.prices.create(price_type: 0, amount: @product.buy_price || 0) if price_params[:price_type] == '1'
          format.html { redirect_to_back(anchor: '#product-structure', fallback_location: products_navigator_path(@product), notice: t('.created')) }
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
        format.html { redirect_to @product, notice: t('.destroyed') }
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
      params.require(:price).permit(:amount, :price_type, :product_id, :min_sell_price, :supplier_id, :currency)
    end
  end
end
