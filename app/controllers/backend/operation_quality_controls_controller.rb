module Backend
  class OperationQualityControlsController < BackendController
    before_action :setup_operation_quality_controls, except: %i[check_frequency_type]

    def new; end

    def create
      @bom = Bom.find(params[:bom_id])
    end

    def destroy; end

    def check_frequency_type; end

    private

    def setup_operation_quality_controls
      @bom = Bom.find(params[:bom_id])
      @product = Product.find(params[:operation]['product_id'])
      @operation = @bom.operations.new(operation_quality_controls: [OperationQualityControl.new])
    end
  end
end
