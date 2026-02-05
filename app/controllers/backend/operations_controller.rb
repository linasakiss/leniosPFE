module Backend
  class OperationsController < BackendController
    before_action :set_product, only: %i[update destroy new_inplace inplace_create]
    before_action :set_operation, only: %i[edit edit_operation_quality_control update preview_pdf destroy new_operation_association
                                           create_operation_association edit_operation_association update_operation_association destroy_operation_association]
    before_action :set_bom, only: %i[create_operation_association update_operation_association destroy_operation_association]
    before_action :set_product_and_bom, only: %i[edit_operation_quality_control new_operation_quality_control new_operation_association edit_operation_association new edit create]
    access_control do
      allow logged_in, only: %i[index preview_pdf]
      allow :administrator, only: %i[new_operation_quality_control new edit edit_operation_quality_control create update destroy new_inplace inplace_create new_operation_association create_operation_association edit_operation_association update_operation_association destroy_operation_association]
    end

    def new_operation_quality_control
      @operation = @bom.operations.new(operation_quality_controls: [OperationQualityControl.new])
    end

    def edit_operation_quality_control; end

    def new_operation_association
      @association = Association.new(final_product_id: @product.id, bom_id: @bom.id, component_id: @product.id)
      @operation_association = OperationAssociation.new
    end

    def create_operation_association
      @product = Product.find_or_create_by(name: params[:product_name])
      @operation = Operation.find_by(id: params[:id])
      @association = Association.find_or_initialize_by(final_product_id: @product.id, bom_id: params.dig(:association, :bom_id))
      @operation_association = OperationAssociation.new(
        operation_association_params.merge(
          operation_id: @operation.id,
          product_id: @product.id
        )
      )

      if @operation_association.save
        redirect_to "#{products_navigator_path(params[:product_id], bom_id: params[:bom_id])}#product-structure", notice: t('.notice')
      else
        flash.now[:alert] = @operation_association.errors.full_messages.to_sentence
        render :new_operation_association, status: :unprocessable_entity
      end
    end

    def edit_operation_association
      @operation_association = OperationAssociation.find_by(operation_id: params[:id], product_id: params[:product_id])
    end

    def update_operation_association
      @operation_association = OperationAssociation.find_by(operation: @operation, product_id: params[:operation_association][:product_id])

      if @operation_association.update(operation_association_params)
        redirect_to products_navigator_path(
          @operation.product.id,
          bom_id: @bom.id,
          anchor: 'product-structure'
        ), notice: t('.notice'), status: :see_other
      else
        format.html { render :edit_operation_association, status: :unprocessable_entity }
      end
    end

    def destroy_operation_association
      @operation_association = OperationAssociation.find_by(operation: @operation, product_id: params[:product_id])
      @operation_association.destroy

      redirect_to products_navigator_path(
        @operation.product.id,
        bom_id: @bom.id,
        anchor: 'product-structure'
      ), notice: t('.notice'), status: :see_other
    end

    def new
      @operation = @bom.operations.new
      @production_custom_properties = production_custom_properties
    end

    def edit
      @production_custom_properties = production_custom_properties
    end

    def preview_pdf; end

    def create
      @operation = @bom.operations.new(operation_params.except(:operations_machines_attributes, :operation_quality_controls_attributes))
      operation_params[:operations_machines_attributes]&.each do |_key, attributes|
        operations_machine = CustomPropertyDecorator.new(@operation.operations_machines.new)
        operations_machine.assign_attributes(attributes.except(:_destroy))
      end

      operation_params[:operation_quality_controls_attributes]&.each do |_key, attributes|
        next if attributes[:_destroy] == 'true'

        operation_quality_control = @operation.operation_quality_controls.build(attributes.except(:_destroy))
        operation_quality_control.frequency_type = attributes[:frequency_type]
        operation_quality_control.control_type = attributes[:control_type] ||= []
        operation_quality_control.assign_attributes(attributes.except(:_destroy))
      end

      if @operation.save
        respond_to do |format|
          format.html { redirect_to products_navigator_path(params[:operation][:parent_product_id], bom_id: params[:operation][:parent_bom_id]) }
        end
      else
        render turbo_stream: turbo_stream.update('new', partial: 'backend/operations/form_quality_control', locals: { operation: @operation,
                                                                                                                      bom: @bom,
                                                                                                                      params: params.merge(parent_product_id: params[:operation][:parent_product_id], bom_id: params[:operation][:parent_bom_id]) })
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
          format.html { redirect_to "#{products_navigator_path(params[:operation][:parent_product_id], bom_id: params[:operation][:parent_bom_id])}#product-structure", alert: operations_machine.errors.full_messages }
        end
      end

      respond_to do |format|
        if @operation.save
          format.html { redirect_to "#{products_navigator_path(params[:operation][:parent_product_id], bom_id: params[:operation][:parent_bom_id])}#product-structure", notice: t('.notice') }
        else
          format.html { redirect_to products_navigator_path(@product), alert: @operation.errors.full_messages }
        end
      end
    end

    def destroy
      if @operation.destroy
        respond_to do |format|
          format.html { redirect_to "#{products_navigator_path(params[:parent_product_id], bom_id: params[:parent_bom_id])}#product-structure", notice: t('.notice') }
          format.json { head :no_content }
        end
      else
        @operation.errors.each { |error| flash[:error] = error.full_message }
        redirect_to products_navigator_path(params[:parent_product_id], bom_id: params[:parent_bom_id], anchor: 'product-structure')
      end
    end

    def new_inplace
      @turbo_frame = params[:turbo_frame]
      @redirect_path = params[:redirect_path]
      @operation = @product.operations.new
      @boms = @product.boms.active_bom
    end

    def inplace_create
      @operation = @product.operations.new(operation_params.except(:operations_machines_attributes))
      @operation.update(bom_id: params[:bom_id], step: 0, operation_type: 0)
      @turbo_frame = params[:turbo_frame]
      @redirect_path = params[:redirect_path]
      if @operation.save
        redirect_to @redirect_path
      else
        render :new_inplace
      end
    end

    private

    def set_operation
      @operation = Operation.find(params[:id])
    end

    def set_product
      @product = Product.find(params[:product_id])
    end

    def set_bom
      @bom = Bom.find(params[:bom_id])
    end

    def set_product_and_bom
      set_product
      set_bom
    end

    def operation_params
      params.require(:operation).permit(
        :name, :document, :operation_type, :product_id, :step, custom_properties: [],
                                                               operations_machines_attributes: [:id, :machine_id, :quantity, :batch_size, :batch_duration, :setup_time, :recurring_setup_time, *custom_properties, :_destroy, :reference],
                                                               operation_quality_controls_attributes: [:id, :type, :v_min, :v_max, :quality_defect_id, :control_value, :frequency_type, :duration, :quantity, :sample_quantity, :unit, :_destroy, { control_type: [] }]
      )
    end

    def operation_association_params
      params.require(:operation_association).permit(:proportion, :unit, :product_id)
    end

    def custom_properties
      CustomProperty.where(related_model: 'OperationsMachine').pluck(:internal_name)
    end

    def production_custom_properties
      CustomProperty.where(related_model: 'Production').pluck(:internal_name)
    end
  end
end
