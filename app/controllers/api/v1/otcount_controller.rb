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

        machine_param_id = point_params.fetch(:machine_id, nil)
        if machine_param_id
          machine = Machine.find(machine_param_id)
          return render json: { errors: "Machine ID not found in leanios: machine_id = #{machine_id}" }, status: :unprocessable_entity unless machine

          unless machine.ot_counter_job_enqued
            machine.update(ot_counter_job_enqued: true)
            Delayed::Job.enqueue(OTCounterJob.new(@current_company.subdomain, machine_param_id))
          end

        else
          machine_ids = point_params['_json']&.map { |point| point.fetch(:machine_id, nil) }&.compact&.uniq
          machine_ids&.each do |machine_id|
            machine = Machine.find(machine_id)
            return render json: { errors: "Machine ID not found in leanios: machine_id = #{machine_id}" }, status: :unprocessable_entity unless machine

            unless machine.ot_counter_job_enqued
              machine.update(ot_counter_job_enqued: true)
              Delayed::Job.enqueue(OTCounterJob.new(@current_company.subdomain, machine_id))
            end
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
