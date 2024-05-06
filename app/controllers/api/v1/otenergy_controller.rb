module Api
  module V1
    class OtenergyController < ApiController
      def create
        ot_energy = Timeseries::OtEnergy.new(@current_company.subdomain)
        if ot_energy.create(point_params.to_h)
          render json: true, status: :ok
        else
          render json: { errors: ot_energy.errors.full_messages }, status: :unprocessable_entity
        end

        machine_param_id = point_params.fetch(:machine_id, nil)
        if machine_param_id
          machine = Machine.find(machine_param_id)
          return render json: { errors: "Machine ID not found in leanios: machine_id = #{machine_id}" }, status: :unprocessable_entity unless machine

          Delayed::Job.enqueue(ElectricityJob.new(@current_company.subdomain, machine_param_id))
        else
          machine_ids = point_params['_json']&.map { |point| point.fetch(:machine_id, nil) }&.compact&.uniq
          machine_ids&.each do |machine_id|
            machine = Machine.find(machine_id)
            return render json: { errors: "Machine ID not found in leanios: machine_id = #{machine_id}" }, status: :unprocessable_entity unless machine

            Delayed::Job.enqueue(ElectricityJob.new(@current_company.subdomain, machine_id))
          end
        end
      end

      private

      def point_params
        multi_points_array_params = params.permit(_json: %w[uuid machine_id timestamp unit value name sensor_id])
        single_point_params = params.permit(:uuid, :machine_id,  :timestamp, :value, :name, :unit, :sensor_id)
        single_point_params[:value] = single_point_params[:value].to_f if single_point_params[:value]
        multi_points_array_params['_json'].each { |point_params| point_params[:value] = point_params[:value].to_f if point_params[:value] } unless multi_points_array_params.empty?
        multi_points_array_params.empty? ? single_point_params : multi_points_array_params
      end
    end
  end
end
