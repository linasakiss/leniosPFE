module Stock
  class AllocatedProductsController < StockController
    before_action :find_allocated_product, except: [:create]

    def create
      @workorder = Workorder.find(allocated_product_params[:workorder_id])
      @packaging = Packaging.find_by(product_id: @workorder.product_id)
      @machine = @workorder.machine
      @scale = @machine&.scales&.first
      @allocated_product = AllocatedProduct.new(allocated_product_params)
      return unless @allocated_product.save!

      redirect_to production_operator_scanner_manufacturing_workorder_path(allocated_product_params[:workorder_id])
    end

    def destroy
      @workorder = @allocated_product.workorder
      @scale = @workorder.machine&.scales&.first

      @association = @allocated_product.product_association
      @allocated_product.destroy
    end

    def update
      @scale = @allocated_product.workorder.machine&.scales&.first
      @allocated_product.update(allocated_product_params)
    end

    private

    def find_allocated_product
      @allocated_product = AllocatedProduct.find(params[:id])
    end

    def allocated_product_params
      params.require(:allocated_product).permit(:workorder_id, :product_id, :association_id, :batch_id, :quantity, :iteration_id)
    end
  end
end
