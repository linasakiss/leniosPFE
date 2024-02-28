module OT
  class ProcessOtFlow
    def initialize(current_company_subdomain)
      @current_company_subdomain = current_company_subdomain
      Apartment::Tenant.switch!(current_company_subdomain)

      @ot_flow_client = Timeseries::OtFlow.new(current_company_subdomain)
    end

    def data
      @data ||= @ot_flow_client.where(processed: 'false').sort_by { |point| point['_time'] }
    end

    def call
      return unless data.any?

      data.each do |point|
        point_value = point['_value'] || 0
        if point_value < -900.0 # When unvalid value
          destroy_point(point)
        else # when value is valid
          flow_sensor = Sensor.smart_find(point['id'])
          if flow_sensor.last_value.zero? # case first point
            flow_sensor.update(last_value: point_value, last_timestamp: point['_time'])
          else # Normal case
            time_diff = (Time.zone.parse(point['_time']) - Time.zone.parse(flow_sensor.last_timestamp)) / 3600
            if time_diff > 1 # If flow_sensor is not sending Data for more than 1 hours, don't increase
              flow_sensor.update(last_value: point_value, last_timestamp: point['_time'])
              destroy_point(point)
              next
            end

            if point_value < flow_sensor.downtime_deadband # case downtime deadband
              flow_sensor.update(last_value: point_value, last_timestamp: point['_time'])
            else # Nomal case - No deadband
              avg_flow_speed = (point_value + flow_sensor.last_value) / 2
              quantity = avg_flow_speed * time_diff * flow_sensor.conversion_coefficient
              new_quantity = flow_sensor.total_count + quantity
              flow_sensor.update(last_value: point_value, last_timestamp: point['_time'], total_count: new_quantity)
            end
            destroy_point(point)

            # Trigger OT-Counter
            ot_count = Timeseries::OtCount.new(@current_company_subdomain)
            counter_sensor = Sensor.find(flow_sensor.counter_sensor_id)
            ot_count.create(uuid: SecureRandom.uuid, sensor_id: counter_sensor.id, counter_type: counter_sensor.sensor_type, machine_id: counter_sensor.machine_id, count: flow_sensor.total_count)
            unless flow_sensor.machine.ot_counter_job_enqued
              Delayed::Job.enqueue(OTCounterJob.new(@current_company_subdomain, counter_sensor.machine_id))
              flow_sensor.machine.update(ot_counter_job_enqued: true)
            end
          end
        end
      end
    end

    def destroy_point(point)
      delete_point(point)
      mark_processed(point)
    end

    def delete_point(point)
      @ot_flow_client.delete_point(point)
    end

    def mark_processed(point)
      data_point = {
        processed: 'true',
        id: point['id'],
        t: DateTime.rfc3339(point['_time']).to_i,
        v: point['_value']
      }
      @ot_flow_client.create(data_point)
    end
  end
end
