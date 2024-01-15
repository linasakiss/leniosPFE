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
      @operation = @product.operations.new(operation_params.except(:operations_machines_attributes))
      operation_params[:operations_machines_attributes]&.each do |_key, attributes|
        operations_machine = CustomPropertyDecorator.new(@operation.operations_machines.new)
        operations_machine.assign_attributes(attributes.except(:_destroy))
      end

      respond_to do |format|
        if @operation.save
          format.html { return redirect_to_back(anchor: '#product-structure', fallback_location: products_navigator_path(@product), notice: t('.notice')) }
        else
          format.html { redirect_to products_navigator_path(@product), alert: @operation.errors.full_messages }
        end
      end
    end

    def update
      @operation.attributes = operation_params.except(:operations_machines_attributes)
      operation_params[:operations_machines_attributes]&.each do |key, attributes|
        operations_machine = @operation.operations_machines.find_by(id: attributes[:id])
        operations_machine ||= @operation.operations_machines.new
        operations_machine = CustomPropertyDecorator.new(operations_machine)
        operations_machine.assign_attributes(attributes.except(:id, :_destroy))
        operations_machine.destroy && next if operation_params[:operations_machines_attributes][key][:_destroy]&.to_s == '1'
        next if operations_machine.save

        respond_to do |format|
          format.html { return redirect_to products_navigator_path(@product), alert: operations_machine.errors.full_messages }
        end
      end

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
      params.require(:operation).permit(:name, :document, :operation_type, :step, operations_machines_attributes: [:id, :machine_id, :quantity, :batch_size, :batch_duration, :setup_time, :recurring_setup_time, *custom_properties, :_destroy, :reference])
    end

    def custom_properties
      CustomProperty.where(related_model: 'OperationsMachine').pluck(:internal_name)
    end
  end
end
