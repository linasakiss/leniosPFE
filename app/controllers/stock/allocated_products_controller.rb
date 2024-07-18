module Stock
  class AllocatedProductsController < StockController
    before_action :find_allocated_product, except: [:create]

    def create
      @workorder = Workorder.find(allocated_product_params[:workorder_id])
      @packaging = Packaging.find_by(product_id: @workorder.product_id)
      @machine = @workorder.machine
      @scale = @machine&.scales&.first
      @scales = Scale.all

      @allocated_product = AllocatedProduct.new(allocated_product_params)
      if @allocated_product.save

        redirect_to production_operator_scanner_manufacturing_workorder_path(allocated_product_params[:workorder_id])
      else
        render turbo_stream: turbo_stream.update('new_production_operator_view_form', partial: 'manufacturing/workorders/batch_operator_scanner_view', locals: { workorder: @workorder,
                                                                                                                                                                 errors: @allocated_product.errors.full_messages })
      end
    end

    def destroy
      @workorder = @allocated_product.workorder
      @scale = @workorder.machine&.scales&.first
      @packaging = Packaging.find_by(product_id: @workorder.product_id)
      @scales = Scale.all

      @association = @allocated_product.product_association
      @allocated_product.destroy
      redirect_to production_operator_scanner_manufacturing_workorder_path(@workorder)
    end

    def update
      @workorder = @allocated_product.workorder
      @scales = Scale.all
      @packaging = Packaging.find_by(product_id: @workorder.product_id)

      @scale = @allocated_product.workorder.machine&.scales&.first

      redirect_to production_operator_scanner_manufacturing_workorder_path(@workorder)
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
