module Stock
  class ProductsController < StockController
    can_edit_on_the_spot is_allowed: :check_edit_default_warehouse_access

    def overview
      @products = Product.all
    end

    def show
      @products = Product.all
      @product = Product.find params[:id]
      @association = Association.new
      @warehouses = Warehouse.all
      @production = @product.productions.new
    end

    def new_clone
      @old_product = Product.find params[:id]
      @product = Product.new(name: "clone - #{@old_product.name}")
    end

    def clone
      old_product = Product.find params[:id]
      @product = Product.new(product_params)
      if @product.save
        @product.clone_associations(old_product)
        redirect_to products_navigator_path(id: @product.id, anchor: 'product-structures')
      else
        render :new_clone
      end
    end

    private

    def check_edit_default_warehouse_access(_object, _field)
      user_has_role_admin?
    end

    def product_params
      params.require(:product).permit(:name, :quantity, :weight, :is_component, :tag_name, :is_semi_finished, :is_final_product, :reference, :customer_reference, :product_category, :code, custom_fields: {}, product_category_ids: [])
    end
  end
end
