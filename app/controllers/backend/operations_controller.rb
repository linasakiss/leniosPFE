module Backend
  class OperationsController < BackendController
    before_action :set_product, only: %i[new create edit edit update destroy]
    before_action :set_operation, only: %i[edit update preview_pdf destroy]

    access_control do
      allow logged_in, only: %i[index preview_pdf]
      allow :administrator, only: %i[new edit create update destroy]
    end

    def new
      @operation = @product.operations.new
    end

    def edit; end

    def preview_pdf; end

    def create
      @operation = @product.operations.new(operation_params)

      respond_to do |format|
        if @operation.save
          format.html { return redirect_to_back(anchor: '#product-structure', fallback_location: products_navigator_path(@product), notice: t('.notice')) }
        else
          format.html { redirect_to products_navigator_path(@product), alert: @operation.errors.full_messages }
        end
      end
    end

    def update
      @operation.attributes = operation_params
      respond_to do |format|
        if @operation.save
          format.html { return redirect_to_back(anchor: '#product-structure', fallback_location: products_navigator_path(@product), notice: t('.notice')) }
        else
          format.html { redirect_to products_navigator_path(@product), alert: @operation.errors.full_messages }
        end
      end
    end

    def destroy
      if @operation.destroy
        respond_to do |format|
          format.html { return redirect_to_back(anchor: '#product-structure', fallback_location: products_navigator_path(@product), notice: t('.notice')) }
          format.json { head :no_content }
        end
      else
        format.html { redirect_to products_navigator_path(@product), alert: @operation.errors.full_messages }
      end
    end

    private

    def set_operation
      @operation = Operation.find(params[:id])
    end

    def set_product
      @product = Product.find(params[:product_id])
    end

    def operation_params
      params.require(:operation).permit(:name, :document, :operation_type, :step, operations_machines_attributes: %i[id machine_id quantity batch_size batch_duration setup_time recurring_setup_time _destroy])
    end
  end
end
