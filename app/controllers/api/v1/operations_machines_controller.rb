module Api
  module V1
    class OperationsMachinesController < ApiController
      before_action :find_product

      def index
        render json: @product.operations, status: :ok
      end

      def show
        operations_machine = OperationsMachine.smart_find(params[:id])
        return render_not_found('OprationsMachine') unless operations_machine

        render json: operations_machine, status: :ok
      end

      def create
        if operation_params[:bom_ref]
          bom = Bom.find_by(reference: operation_params[:bom_ref])
          return render_not_found("BoM with reference [#{operation_params[:bom_ref]}]") if bom.blank?

        end
        operation = @product.operations.create(name: operation_params[:operation_name], step: operation_params[:step], operation_type: 0, bom_id: bom.id)
        return render json: { errors: operation.errors }, status: :unprocessable_entity unless operation.valid?

        operation_machine = operation.operations_machines.build(operations_machine_params.except(:machine_ref, :bom_ref))
        if operations_machine_params[:machine_ref]
          machine = Machine.smart_find(operations_machine_params[:machine_ref])
          return render_not_found("Machine with reference [#{operations_machine_params[:machine_ref]}]") if machine.blank?

          operation_machine.machine_id = machine.id
        end

        if operation_machine.save
          render json: operation_machine, status: :ok
        else
          render json: { errors: operation_machine.errors }, status: :unprocessable_entity
        end
      end

      def update
        operations_machine = OperationsMachine.smart_find(params[:id])
        return render json: { errors: operations_machine.errors }, status: :unprocessable_entity unless operations_machine.valid?

        operation = operations_machine.operation
        if operation_params.present?
          operation.name = operation_params[:operation_name] if operation_params[:operation_name]
          operation.step = operation_params[:step] if operation_params[:step]
          operation.save!
          if operations_machine_params[:machine_ref]
            machine = Machine.smart_find(operations_machine_params[:machine_ref])
            return render_not_found("Machine with reference [#{operations_machine_params[:machine_ref]}]") if machine.nil?

            operations_machine.machine_id = machine.id
          end
        end
        if params[:operations_machine].present? ? operations_machine.update(operations_machine_params) : operations_machine.save
          render json: operations_machine, status: :ok
        else
          render json: { errors: operations_machine.errors }, status: :unprocessable_entity
        end
      end

      private

      def operations_machine_params
        params.require(:operations_machine).permit(
          :batch_size,
          :batch_duration,
          :setup_time,
          :recurring_setup_time,
          :reference,
          :machine_ref,
          :product_id
        )
      end

      def operation_params
        params.permit(
          :machine_ref,
          :step,
          :operation_name,
          :bom_ref
        )
      end

      def find_product
        @product = Product.smart_find(params[:product_id])
        return render_not_found('Product') unless @product
      end

      def render_not_found(resource)
        error_info = { error: "#{resource}-not-found" }
        render json: error_info.to_json, status: :not_found
      end
    end
  end
end
