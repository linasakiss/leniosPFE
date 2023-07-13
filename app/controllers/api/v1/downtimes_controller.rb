module Api
  module V1
    class DowntimesController < ApiController
      def index
        @downtimes = Downtime.filtred_params(params).all
        render json: @downtimes, status: :ok
      end

      def show
        @downtime = Downtime.find_by(id: params[:id])
        if @downtime.nil?
          error_info = { error: 'downtime-not-found' }
          render json: error_info.to_json, status: :not_found
        else
          render json: @downtime, status: :ok
        end
      end

      def create
        @downtime = Downtime.new(downtime_params)
        if @downtime.save
          render json: @downtime, status: :ok
        else
          render json: { errors: @downtime.errors }, status: :unprocessable_entity
        end
      end

      def update
        @downtime = Downtime.find(params[:id])
        if @downtime.update(downtime_params)
          render json: @downtime, status: :ok
        else
          render json: { errors: @downtime.errors }, status: :unprocessable_entity
        end
      end

      private

      def downtime_params
        params.require(:downtime).permit(
          :downtime_issue_id,
          :duration,
          :end_datetime,
          :note,
          :planned,
          :machine_id,
          :user_id,
          :workorder_ids
        )
      end
    end
  end
end
