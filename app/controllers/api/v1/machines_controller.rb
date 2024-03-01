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
