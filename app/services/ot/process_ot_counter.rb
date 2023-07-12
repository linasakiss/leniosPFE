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

      @last_production = Production.where(machine_id: machine_id).order(date: :asc).last
      @last_downtime = Downtime.where(machine_id: machine_id).order(end_datetime: :asc).last

      @last_production_counter = @last_production&.good_parts_last_counter_value || 0
      @last_downtime_date = @last_downtime&.end_datetime || 0

      @last_production_date = @last_production&.date || 0
      @production_duration = @last_production&.duration || 0
    end

    def data
      @data ||= @ot_count_client.where(processed: 'false', machine_id: @machine_id).sort_by { |point| point['_time'] }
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
        speed: speed_point.to_s,
        timestamp: DateTime.rfc3339(point['_time']).to_i,
        count: point['_value']
      }
      @ot_count_client.create(data_point)
    end

    def call
      return 'No new points found' if @data.empty?

      if @last_production.nil? && @last_downtime.nil?
        process_points_without_older_records
      else
        process_points
      end
    end

    #  *** when we haven't any downtime or any production ***
    def process_points_without_older_records
      return if @data.length < 2

      counter_diff = @data[1]['_value'] - @data[0]['_value']
      time_diff = (Time.zone.parse(@data[1]['_time']) - Time.zone.parse(@data[0]['_time'])) / 3600
      return unless counter_diff.positive?

      @last_production_date = Time.zone.parse(@data[1]['_time'])
      @last_production_counter = @data[1]['_value']
      @production_duration = time_diff
      speed_point = counter_diff / time_diff
      @last_production = Production.create(date: @last_production_date, quantity: counter_diff, duration: time_diff, machine_id: data[1]['machine_id'].to_i, status: :open, good_parts_last_counter_value: @last_production_counter)
      delete_point(@data[0])
      mark_processed(@data[0], speed_point)
      delete_point(@data[1])
      mark_processed(@data[1], speed_point)
      return unless counter_diff.zero?

      @last_downtime_date = Time.zone.parse(data[1]['_time'])
      @last_downtime_duration = time_diff
      @last_downtime = Downtime.create(duration: time_diff, end_datetime: Time.zone.parse(@data[1]['_time']), machine_id: data[1]['machine_id'], status: :open)
      speed_point = 0
      delete_point(@data[0])
      mark_processed(@data[0], speed_point)
      delete_point(@data[1])
      mark_processed(@data[1], speed_point)
    end

    def process_points
      @data.each_with_index do |point, _i|
        counter_diff = point['_value'] - @last_production_counter
        @last_production_counter = point['_value']

        if counter_diff.negative?	# If counter restarted
          @last_production_counter = 0
          counter_diff = point['_value'] - @last_production_counter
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
            delete_point(point)
            mark_processed(point, speed_point)
          end
        else # if last record is a downtime
          hourly_time_diff = (Time.zone.parse(point['_time']) - @last_downtime_date).to_f / 3600
          if counter_diff.zero?	# If still a downtime
            @last_downtime_duration = @last_downtime.duration + hourly_time_diff
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime.update(duration: @last_downtime_duration, end_datetime: @last_downtime_date)
            speed_point = 0
            delete_point(point)
            mark_processed(point, speed_point)
          end
          if counter_diff.positive?	# If a production started
            @last_production_date = Time.zone.parse(point['_time'])
            speed_point = counter_diff / hourly_time_diff
            @last_production = Production.create(date: @last_production_date, quantity: counter_diff, duration: hourly_time_diff, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: @last_production_counter)
            delete_point(point)
            mark_processed(point, speed_point) #= counter_diff / hourly_time_diff)
          end

        end
      end
      'was proceed by process_points'
    end
  end
end
