module OT
  class ProcessOtCounter
    DOWNTIME_TRESHHOLD = 0.0166

    def initialize(current_company, machine_id)
      Apartment::Tenant.switch!(current_company)

      @ot_count_client = Timeseries::OtCount.new(current_company)
      @machine_id = machine_id
      return unless data.any?

      @machine = Machine.find(machine_id)
      raise 'machine_not_found' unless @machine

      @last_production = Production.where(machine_id: @machine_id).order(date: :asc).last
      @last_downtime = Downtime.where(machine_id: machine_id).order(end_datetime: :asc).last

      @last_production_counter = @last_production&.good_parts_last_counter_value || 0
      @last_production_defective_quantity = @last_production&.bad_parts_last_counter_value || 0
      @last_downtime_date = @last_downtime&.end_datetime || 0
      @last_production_date = @last_production&.date || 0
      @production_duration = @last_production&.duration || 0
    end

    def data
      @data ||= @ot_count_client.where(processed: 'false', machine_id: @machine_id).sort_by { |point| point['_time'] }
    end

    def good_parts_data
      @good_parts_data ||= @ot_count_client.where(processed: 'false', machine_id: @machine_id, counter_type: 'good_parts').sort_by { |point| point['_time'] }
    end

    def bad_parts_data
      @bad_parts_data ||= @ot_count_client.where(processed: 'false', machine_id: @machine_id, counter_type: 'bad_parts').sort_by { |point| point['_time'] }
    end

    def delete_point(point)
      @ot_count_client.delete(point['uuid'])
    end

    def mark_processed(point, speed_point)
      data_point = {
        uuid: point['uuid'],
        processed: 'true',
        machine_id: point['machine_id'],
        product_id: point['product_id'],
        counter_type: point['counter_type'],
        sensor_id: point['sensor_id'],
        speed: speed_point.to_s,
        timestamp: DateTime.rfc3339(point['_time']).to_i,
        count: point['_value']
      }
      @ot_count_client.create(data_point)
    end

    def call
      return 'No new points found' if data.nil?

      if @last_production.nil? && @last_downtime.nil?
        process_points_without_older_records
      else
        process_points
      end
    end

    #  *** when we haven't any downtime or any production ***
    def process_points_without_older_records
      return if good_parts_data.length < 2 && bad_parts_data.length < 2

      if @good_parts_data.present? && good_parts_data.length >= 2
        counter_diff = @good_parts_data[1]['_value'] - @good_parts_data[0]['_value']
        if counter_diff.positive?
          time_diff = (Time.zone.parse(@good_parts_data[1]['_time']) - Time.zone.parse(@good_parts_data[0]['_time'])) / 3600
          @last_production_date = Time.zone.parse(@good_parts_data[1]['_time'])
          @last_production_counter = @good_parts_data[1]['_value']
          @production_duration = time_diff
          speed_point = counter_diff / time_diff
          @last_production = Production.create(date: @last_production_date, defective_quantity: 0, quantity: counter_diff, duration: time_diff, machine_id: @good_parts_data[1]['machine_id'].to_i, status: :open, good_parts_last_counter_value: @last_production_counter)
        else
          @last_downtime_date = Time.zone.parse(@good_parts_data[1]['_time'])
          @last_downtime_duration = time_diff
          @last_downtime = Downtime.create(duration: time_diff, end_datetime: Time.zone.parse(@good_parts_data[1]['_time']), machine_id: @good_parts_data[1]['machine_id'], status: :open)
          speed_point = 0
        end
        delete_point(@good_parts_data[0])
        mark_processed(@good_parts_data[0], speed_point)
        delete_point(@good_parts_data[1])
        mark_processed(@good_parts_data[1], speed_point)
      else
        bad_parts_counter = @bad_parts_data[1]['_value'] - @bad_parts_data[0]['_value']
        if bad_parts_counter.positive?
          time_diff = (Time.zone.parse(@bad_parts_data[1]['_time']) - Time.zone.parse(@bad_parts_data[0]['_time'])) / 3600
          @last_production_date = Time.zone.parse(@bad_parts_data[1]['_time'])
          @last_production_defective_quantity = @bad_parts_data[1]['_value']
          @production_duration = time_diff
          speed_point = bad_parts_counter / time_diff
          @last_production = Production.create(date: @last_production_date, quantity: 0, defective_quantity: bad_parts_counter, duration: time_diff, machine_id: @bad_parts_data[1]['machine_id'].to_i, status: :open, bad_parts_last_counter_value: @last_production_defective_quantity)
          @bad_parts_data.each_with_index do |point, _i|
            sensor_id = point['sensor_id']
            sensor = @machine.sensors.find(sensor_id)
            sensor.update_columns(ot_data: sensor.ot_data.merge(sensor_value: @last_production_defective_quantity))
          end
        else
          @last_downtime_date = Time.zone.parse(@bad_parts_data[1]['_time'])
          @last_downtime_duration = time_diff
          @last_downtime = Downtime.create(duration: time_diff, end_datetime: Time.zone.parse(@bad_parts_data[1]['_time']), machine_id: @bad_parts_data[1]['machine_id'], status: :open)
          speed_point = 0
        end
        delete_point(@bad_parts_data[0])
        mark_processed(@bad_parts_data[0], speed_point)
        mark_processed(@bad_parts_data[1], speed_point)
      end
    end

    #  *** when we have a downtime or a production ***
    def process_points
      good_parts_data.each_with_index do |point, _i|
        counter_diff = point['_value'] - @last_production_counter
        @last_production_counter = point['_value']

        if counter_diff.negative?	# If counter restarted
          @last_production_counter = point['_value']
        end

        if @last_production_date > @last_downtime_date # last record is a production
          time_diff = (Time.zone.parse(point['_time']) - @last_production_date).to_f / 3600
          if counter_diff.zero? && (time_diff >= @machine.downtime_threshold_in_hours) # Counter didn't changed and threshold exceeded
            @last_downtime = Downtime.create(duration: time_diff, end_datetime: Time.zone.parse(point['_time']), machine_id: point['machine_id'], status: :open)
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime_duration = time_diff
          end
          speed_point = 0
          delete_point(point)
          mark_processed(point, speed_point)

          if counter_diff.positive? # Counter value has changed
            if time_diff >= @machine.downtime_threshold_in_hours # we haven't recive any point for a duration great that THREASHOLD
              # create downtime for a duration equal to time diff
              @last_downtime_date = Time.zone.parse(point['_time']) - 1.second
              @last_downtime_duration = time_diff
              @last_downtime = Downtime.create(duration: @last_downtime_duration, end_datetime: @last_downtime_date, machine_id: point['machine_id'], status: :open)

              # create a production of quantity = counter_diff date = point[date]
              @last_production_date = Time.zone.parse(point['_time'])
              @last_production = Production.create(date: @last_production_date, quantity: counter_diff, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: @last_production_counter)
              speed_point = 0
            else
              @last_production_quantity = @last_production.quantity + counter_diff
              @last_production_date = Time.zone.parse(point['_time'])
              @production_duration = @last_production.duration + time_diff
              speed_point = counter_diff / time_diff
              @last_production.update(date: @last_production_date, quantity: @last_production_quantity, duration: @production_duration, machine_id: point['machine_id'], good_parts_last_counter_value: @last_production_counter)
            end
            mark_processed(point, speed_point)
            delete_point(point)
          end
        else # if last record is a downtime
          hourly_time_diff = (Time.zone.parse(point['_time']) - @last_downtime_date).to_f / 3600
          if counter_diff.zero?	# If still a downtime
            @last_downtime_duration = @last_downtime.duration + hourly_time_diff
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime.update(duration: @last_downtime_duration, end_datetime: @last_downtime_date)
            speed_point = 0
            mark_processed(point, speed_point)
            delete_point(point)
          end
          if counter_diff.positive?	# If a production started
            @last_production_date = Time.zone.parse(point['_time'])
            speed_point = counter_diff / hourly_time_diff
            @last_production = Production.create(date: @last_production_date, quantity: counter_diff, duration: hourly_time_diff, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: @last_production_counter)
            mark_processed(point, speed_point)
            delete_point(point)
          end
        end
      end

      bad_parts_data.each_with_index do |point, _i|
        point_value = point['_value']
        sensor_id = point['sensor_id']
        sensor = @machine.sensors.find(sensor_id)
        sensor_value = sensor.sensor_value
        bad_parts_counter = point_value - sensor_value
        if bad_parts_counter.negative?
          sensor.update_columns(ot_data: sensor.ot_data.merge(sensor_value: 0))
          speed_point = 0
          mark_processed(point, speed_point)
          delete_point(point)
        end

        if @last_production_date > @last_downtime_date # last record is a production
          time_diff = (Time.zone.parse(point['_time']) - @last_production_date).to_f / 3600
          if bad_parts_counter.zero? && (time_diff >= @machine.downtime_threshold_in_hours) # Counter didn't changed and threshold exceeded
            @last_downtime = Downtime.create(duration: time_diff, end_datetime: Time.zone.parse(point['_time']), machine_id: point['machine_id'], status: :open)
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime_duration = time_diff
            speed_point = 0
          elsif bad_parts_counter.positive?
            if time_diff >= @machine.downtime_threshold_in_hours # we haven't recive any point for a duration great that THREASHOLD
              # create downtime for a duration equal to time diff
              @last_downtime_date = Time.zone.parse(point['_time']) - 1.second
              @last_downtime_duration = time_diff
              @last_downtime = Downtime.create(duration: @last_downtime_duration, end_datetime: @last_downtime_date, machine_id: point['machine_id'], status: :open)

              @last_production_date = Time.zone.parse(point['_time'])
              @last_production = Production.create(date: @last_production_date, quantity: 0, duration: @production_duration, machine_id: point['machine_id'], bad_parts_last_counter_value: point_value, defective_quantity: @last_production.defective_quantity + (point_value - sensor.sensor_value))
              sensor.update_columns(ot_data: sensor.ot_data.merge(sensor_value: point_value))
              speed_point = 0
            else
              @last_production_date = Time.zone.parse(point['_time'])
              time_diff = (Time.zone.parse(point['_time']) - @last_production_date).to_f / 3600
              @production_duration = @last_production.duration + time_diff
              speed_point = bad_parts_counter / time_diff
              @last_production.update(date: @last_production_date, duration: @production_duration, machine_id: point['machine_id'], bad_parts_last_counter_value: point_value, defective_quantity: @last_production.defective_quantity + (point_value - sensor.sensor_value))
              sensor.update_columns(ot_data: sensor.ot_data.merge(sensor_value: point_value))
            end
          end
        else # if last record is a downtime
          hourly_time_diff = (Time.zone.parse(point['_time']) - @last_downtime_date).to_f / 3600
          if bad_parts_counter.zero?	# If still a downtime
            @last_downtime_duration = @last_downtime.duration + hourly_time_diff
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime.update(duration: @last_downtime_duration, end_datetime: @last_downtime_date)
            speed_point = 0
          elsif bad_parts_counter.positive?	# If a production started
            @last_production_date = Time.zone.parse(point['_time'])
            speed_point = bad_parts_counter / hourly_time_diff
            @last_production = Production.create(date: @last_production_date, duration: hourly_time_diff, quantity: 0, machine_id: point['machine_id'].to_i, bad_parts_last_counter_value: point_value, status: :open, defective_quantity: @last_production.defective_quantity + (point_value - sensor.sensor_value))
            sensor.update_columns(ot_data: sensor.ot_data.merge(sensor_value: point_value))
          end
        end
        mark_processed(point, speed_point)
        delete_point(point)
      end
      'was proceed by process_points'
    end
  end
end
