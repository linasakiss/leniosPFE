module Api
  module V1
    class OtcountController < ApiController
      def create
        ot_count = Timeseries::OtCount.new(@current_company.subdomain)
        if ot_count.create(point_params.to_h)
          render json: true, status: :ok
        else
          render json: { errors: ot_count.errors.full_messages }, status: :unprocessable_entity
        end

        machine = point_params.fetch(:machine_id, nil)
        if machine
          Delayed::Job.enqueue(OTCounterJob.new(@current_company.subdomain, machine))
        else
          machine_ids = point_params['_json']&.map { |point| point.fetch(:machine_id, nil) }&.compact&.uniq
          machine_ids&.each do |machine_id|
            Delayed::Job.enqueue(OTCounterJob.new(@current_company.subdomain, machine_id))
          end
        end
      end

      private

      def point_params
        array_params = params.permit(_json: %w[uuid product_id machine_id processed speed counter_type timestamp count sensor_id])
        array_params.empty? ? params.permit(:uuid, :product_id, :machine_id, :processed, :speed, :counter_type, :timestamp, :count, :sensor_id) : array_params
      end
    end
  end
end
