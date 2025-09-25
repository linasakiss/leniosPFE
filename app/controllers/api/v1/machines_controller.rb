module Api
  module V1
    class MachinesController < ApiController
      def index
        @machines = Machine.undeleted_machine.includes(workorders: :product).filtred_params(params).all
        render json: @machines, status: :ok
      end

      def show
        @machine = Machine.undeleted_machine.includes(workorders: :product).smart_find(params[:id])
        if @machine.nil?
          error_info = { error: 'machine-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @machine, status: :ok
        end
      end

      def create
        @machine = Machine.new(machine_params)
        @machine.name = @machine.reference if @machine.name.blank?
        if @machine.save
          @machine.reload
          render json: @machine, status: :ok
        else
          render json: { errors: @machine.errors }, status: :unprocessable_entity
        end
      end

      def update
        @machine = Machine.undeleted_machine.includes(workorders: :product).find_by(reference: params[:id])
        if @machine.update(machine_params)
          render json: @machine, status: :ok
        else
          render json: { errors: @machine.errors }, status: :unprocessable_entity
        end
      end

      def increment_production
        @machine = Machine.undeleted_machine.find_by(reference: params[:id])

        unless @machine
          return render json: { error: 'machine-not-found' }, status: :not_found
        end

        production = @machine.productions.where(status: 'progress').last

        unless production

          workorder = @machine.workorders.production.last
          if params['increment_packaging'] == true
            packaging = Packaging.find_by(quantity: params[:packaging_quantity]) if params[:packaging_quantity]
            packaging ||= workorder.product.packagings.first
            production = workorder.productions.create(machine: @machine, duration: 0.000001, status: 2, product_id: workorder.product_id, bom_id: workorder.bom_id || workorder.product.default_bom.id, user_id: workorder.user_id,  quantity: 0, date: Time.zone.now, packaging_quantity: 0, quantity_type: 'Packaging', packaging: packaging)
          else
            production = workorder.productions.create(machine: @machine, duration: 0.000001, status: 2, product_id: workorder.product_id, bom_id: workorder.bom_id || workorder.product.default_bom.id, user_id: workorder.user_id,  quantity: 0, date: Time.zone.now, packaging_quantity: 0, quantity_type: 'Piece')
          end
        end

        case production.quantity_type
        when 'Piece'
          quantity = production.quantity + 1
          packaging_quantity = nil
        when 'Packaging'
          quantity = production.quantity + (production.packaging&.quantity || 0)
          packaging_quantity = production.packaging_quantity + 1
        else
          quantity = production.quantity + 1
          packaging_quantity = production.packaging_quantity
        end

        if production.update(quantity: quantity, duration: ((Time.zone.now - production.date) / 3600), packaging_quantity: packaging_quantity)
          render json: production, status: :ok
        else
          render json: { errors: production.errors }, status: :unprocessable_entity
        end
      end

      private

      def machine_params
        params.require(:machine).permit(
          :uuid,
          :reference,
          :name,
          :description,
          :temperature,
          :humidity,
          :product_name,
          :user_name,
          :expiration_date
        )
      end
    end
  end
end
