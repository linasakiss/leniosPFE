module OT
  class ProcessOtCounter
    DOWNTIME_TRESHHOLD = 0.0166

    def initialize(current_company, machine_id)
      Apartment::Tenant.switch!(current_company)

      @ot_count_client = Timeseries::OtCount.new(current_company)
      @current_company = Company.where(subdomain: current_company).first
      @machine_id = machine_id
      return unless data.any?

      @machine = Machine.find(machine_id)
      raise 'machine_not_found' unless @machine

      @last_production = Production.where(machine_id: @machine_id).order(date: :asc).last
      @last_downtime = Downtime.where(machine_id: machine_id).order(end_datetime: :asc).last
      @last_production_counter = @last_production&.good_parts_last_counter_value || 0
      @last_production_defective_quantity = @last_production&.bad_parts_last_counter_value || 0
      @all_parts_quantity = @last_production&.total_qty || 0
      @last_downtime_date = @last_downtime&.end_datetime || Time.zone.at(0)
      @last_production_date = @last_production&.date || Time.zone.at(0)
      @production_duration = @last_production&.duration || 0
      @last_point_enddate = @last_point_enddate || @last_production&.date || @last_downtime&.end_datetime
      @shift_id = Shift.current&.id || 0
    end

    def data
      @data ||= @ot_count_client.where(processed: 'false', machine_id: @machine_id).sort_by { |point| point['_time'] }
    end

    def all_parts_data
      @all_parts_data ||= @ot_count_client.where(processed: 'false', machine_id: @machine_id, counter_type: 'all_parts').sort_by { |point| point['_time'] }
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
      return if good_parts_data.length < 2 && bad_parts_data.length < 2 && all_parts_data.length < 2

      sensor_ids = Sensor.pluck(:id) || []
      data.each do |point, _i|
        sensor_id = point['sensor_id']
        next if sensor_ids.include?(sensor_id)

        Rails.logger.debug "Sensor with ID #{sensor_id} not found"
        delete_point(point)
        mark_processed(point, 0)
      end

      if @good_parts_data.present? && @good_parts_data.length >= 2
        counter_diff = @good_parts_data[1]['_value'] - @good_parts_data[0]['_value']
        time_diff = (Time.zone.parse(@good_parts_data[1]['_time']) - Time.zone.parse(@good_parts_data[0]['_time'])) / 3600
        sensor = @machine.sensors.find(@good_parts_data[1]['sensor_id'])
        if counter_diff.positive?
          @last_production_date = Time.zone.parse(@good_parts_data[1]['_time'])
          @last_production_counter = @good_parts_data[1]['_value']
          @production_duration = time_diff
          speed_point = counter_diff / time_diff
          if @machine.workorders.count == 1
            workorder = Workorder.where(machine_id: @machine)[0]
            @last_production = Production.create!(workorder_id: workorder.id, user_id: User.first, product_id: workorder.product_id, number: Production.number_from_id, date: @last_production_date, defective_quantity: 0, good_parts_initial_value: @good_parts_data[0]['_value'], quantity: counter_diff, duration: time_diff, machine_id: @good_parts_data[1]['machine_id'].to_i, status: :open, good_parts_last_counter_value: @good_parts_data[1]['_value'], total_qty: counter_diff, shift_id: @shift_id)
            workorder.update(status: 'production')
          else
            @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, defective_quantity: 0, good_parts_initial_value: @good_parts_data[0]['_value'], quantity: counter_diff, duration: time_diff, machine_id: @good_parts_data[1]['machine_id'].to_i, status: :open, good_parts_last_counter_value: @good_parts_data[1]['_value'], total_qty: counter_diff, shift_id: @shift_id)
          end
        else
          @last_downtime_date = Time.zone.parse(@good_parts_data[1]['_time'])
          @last_downtime_duration = time_diff
          @last_downtime = Downtime.create(duration: time_diff, end_datetime: Time.zone.parse(@good_parts_data[1]['_time']), machine_id: @good_parts_data[1]['machine_id'], status: :open, shift_id: @shift_id)
          speed_point = 0
        end
        sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: @good_parts_data[1]['_value']))
        delete_point(@good_parts_data[0])
        mark_processed(@good_parts_data[0], speed_point)
        delete_point(@good_parts_data[1])
        mark_processed(@good_parts_data[1], speed_point)

      elsif @bad_parts_data.length >= 2 && @bad_parts_data.present?
        bad_parts_counter = @bad_parts_data[1]['_value'] - @bad_parts_data[0]['_value']
        time_diff = (Time.zone.parse(@bad_parts_data[1]['_time']) - Time.zone.parse(@bad_parts_data[0]['_time'])) / 3600
        sensor = @machine.sensors.find(@bad_parts_data[1]['sensor_id'])
        if bad_parts_counter.positive?
          @last_production_date = Time.zone.parse(@bad_parts_data[1]['_time'])
          @last_production_defective_quantity = @bad_parts_data[1]['_value']
          @production_duration = time_diff
          speed_point = bad_parts_counter / time_diff
          if @machine.workorders.count == 1
            workorder = Workorder.where(machine_id: @machine)[0]
            @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: @last_production_date, quantity: 0, defective_quantity: bad_parts_counter, duration: time_diff, machine_id: @bad_parts_data[1]['machine_id'].to_i, status: :open, bad_parts_last_counter_value: @last_production_defective_quantity, total_qty: bad_parts_counter, shift_id: @shift_id)
            workorder.update(status: 'production')
          else
            @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, quantity: 0, defective_quantity: bad_parts_counter, duration: time_diff, machine_id: @bad_parts_data[1]['machine_id'].to_i, status: :open, bad_parts_last_counter_value: @last_production_defective_quantity, total_qty: bad_parts_counter, shift_id: @shift_id)
          end
        else
          @last_downtime_date = Time.zone.parse(@bad_parts_data[1]['_time'])
          @last_downtime_duration = time_diff
          @last_downtime = Downtime.create(duration: time_diff, end_datetime: Time.zone.parse(@bad_parts_data[1]['_time']), machine_id: @bad_parts_data[1]['machine_id'], status: :open, shift_id: @shift_id)
          speed_point = 0
        end
        sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: @bad_parts_data[1]['_value']))
        delete_point(@bad_parts_data[0])
        mark_processed(@bad_parts_data[0], speed_point)
        delete_point(@bad_parts_data[1])
        mark_processed(@bad_parts_data[1], speed_point)

      elsif @all_parts_data.present? && @good_parts_data.empty? && @bad_parts_data.empty? && @all_parts_data.length >= 2
        all_parts_counter_diff = @all_parts_data[1]['_value'] - @all_parts_data[0]['_value']
        time_diff = (Time.zone.parse(@all_parts_data[1]['_time']) - Time.zone.parse(@all_parts_data[0]['_time'])) / 3600
        sensor = @machine.sensors.find(@all_parts_data[1]['sensor_id'])
        if all_parts_counter_diff.positive?
          @last_production_date = Time.zone.parse(@all_parts_data[1]['_time'])
          @all_parts_quantity = @all_parts_data[1]['_value']
          @production_duration = time_diff
          speed_point = all_parts_counter_diff / time_diff
          @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, total_qty: all_parts_counter_diff, quantity: all_parts_counter_diff, duration: time_diff, machine_id: @all_parts_data[1]['machine_id'].to_i, status: :open, all_parts_last_counter_value: all_parts_counter_diff, shift_id: @shift_id)
        else
          @last_downtime_date = Time.zone.parse(@all_parts_data[1]['_time'])
          @last_downtime_duration = time_diff
          @last_downtime = Downtime.create(duration: time_diff, end_datetime: Time.zone.parse(@all_parts_data[1]['_time']), machine_id: @all_parts_data[1]['machine_id'], status: :open, shift_id: @shift_id)
          speed_point = 0
        end
        sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: @all_parts_data[1]['_value']))
        delete_point(@all_parts_data[0])
        mark_processed(@all_parts_data[0], speed_point)
        delete_point(@all_parts_data[1])
        mark_processed(@all_parts_data[1], speed_point)
      end
    end

    def process_good_parts(sensor, point_value, point)
      good_parts_count = sensor.good_parts_count
      counter_diff = point_value - good_parts_count
      if counter_diff.negative?	# If counter restarted
        sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: 0))
        speed_point = 0
        delete_point(point)
        mark_processed(point, speed_point)
      end

      if @last_production_date >= @last_downtime_date # last record is a production
        hours_shifting = @current_company.working_day_hours_shifting
        time_diff = (Time.zone.parse(point['_time']) - @last_production_date).to_f / 3600
        if counter_diff.zero? # counter didnt change
          if time_diff >= @machine.downtime_threshold_in_hours # treshhold exceeded
            @last_downtime = Downtime.create(duration: time_diff, end_datetime: Time.zone.parse(point['_time']), machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime_duration = time_diff
          end
          speed_point = 0
          delete_point(point)
          mark_processed(point, speed_point)
        end

        if counter_diff.positive? # Counter value has changed
          if time_diff >= @machine.downtime_threshold_in_hours # we haven't recive any point for a duration great that THREASHOLD
            # create downtime for a duration equal to time diff
            @last_downtime_date = Time.zone.parse(point['_time']) - 1.second
            @last_downtime_duration = (Time.zone.parse(point['_time']) - Time.zone.parse(point['_time']).beginning_of_day + hours_shifting.hours).to_f / 3600
            @last_downtime = Downtime.create(duration: @last_downtime_duration, end_datetime: @last_downtime_date, machine_id: point['machine_id'], status: :open, shift_id: @shift_id)

            # create a production of quantity = counter_diff date = point[date]
            @last_production_date = Time.zone.parse(point['_time'])
            if @machine.workorders.count == 1
              workorder = Workorder.where(machine_id: @machine)[0]
              @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: @last_production_date, quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @shift_id)
              workorder.update(status: 'production')
            else
              @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @shift_id)
            end
            sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
            speed_point = 0

          else
            @last_production_date = Time.zone.parse(point['_time'])
            @production_duration = @last_production.duration + time_diff
            if Time.zone.parse(point['_time']) > @last_point_enddate.end_of_day + hours_shifting.hours && Shift.undeleted_shift.count.zero?
              @last_point_enddate = Time.zone.parse(point['_time']).end_of_day
              @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @shift_id)
              sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
              speed_point = 0
            else
              speed_point = counter_diff / time_diff
              good = @last_production.quantity + counter_diff # Case We are working on the logic of {Good/Bad}
              if @last_production.good_parts_initial_value.zero?
                @last_production_quantity = (point_value - good_parts_count)
                @last_production.good_parts_initial_value = good_parts_count
              else
                @last_production_quantity = (point_value - @last_production.good_parts_initial_value)
              end
              if @last_production_quantity > @last_production.total_qty && @last_production.all_parts_last_counter_value != 0 # Case We exceeded the all parts counter value
                bad_parts = 0
                @last_production.update(date: @last_production_date, quantity: @last_production_quantity, defective_quantity: bad_parts, duration: @production_duration, machine_id: point['machine_id'], good_parts_last_counter_value: @last_production_quantity, total_qty: @last_production_quantity, shift_id: @shift_id)
              elsif @last_production_quantity <= @last_production.total_qty && @last_production.all_parts_last_counter_value != 0 # Case We haven't exceeded the all parts counter value && we havnt started from 0
                bad_parts = @last_production.total_qty - @last_production_quantity
                @last_production.update(date: @last_production_date, quantity: @last_production_quantity, defective_quantity: bad_parts, duration: @production_duration, machine_id: point['machine_id'], good_parts_last_counter_value: @last_production_quantity, shift_id: @shift_id)
              elsif @last_production.all_parts_last_counter_value.zero? # Case We are working on the logic of {Good/Bad}
                @last_production.update(date: @last_production_date, quantity: good, duration: @production_duration, machine_id: point['machine_id'], good_parts_last_counter_value: point['_value'], total_qty: @last_production.total_qty + counter_diff, shift_id: @shift_id)
              end
              sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
            end
          end
          delete_point(point)
          mark_processed(point, speed_point)
        end

      else # if last record is a downtime
        hourly_time_diff = (Time.zone.parse(point['_time']) - @last_downtime_date).to_f / 3600
        if counter_diff.zero? # If still a downtime
          hours_shifting = @current_company.working_day_hours_shifting
          if Time.zone.parse(point['_time']) > @last_point_enddate.end_of_day + hours_shifting.hours	&& Shift.undeleted_shift.count.zero?
            @last_point_enddate = Time.zone.parse(point['_time']).end_of_day
            @last_downtime_duration = (Time.zone.parse(point['_time']) - (Time.zone.parse(point['_time']).beginning_of_day + hours_shifting.hours)).to_i / 3600
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime = Downtime.create(duration: @last_downtime_duration, end_datetime: @last_downtime_date, machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
          else
            @last_downtime_duration = @last_downtime.duration + hourly_time_diff
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime.update(duration: @last_downtime_duration, end_datetime: @last_downtime_date, shift_id: @shift_id)
          end
          speed_point = 0
          delete_point(point)
          mark_processed(point, speed_point)
        end

        if counter_diff.positive?	# If a production started
          @last_production_date = Time.zone.parse(point['_time'])
          speed_point = counter_diff / hourly_time_diff
          if @machine.workorders.count == 1
            workorder = Workorder.where(machine_id: @machine)[0]
            @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: @last_production_date, quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @shift_id)
            workorder.update(status: 'production')
          else
            @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @shift_id)
          end
          sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
          delete_point(point)
          mark_processed(point, speed_point)
        end
      end
    end

    def bad_parts_process(sensor, point_value, point)
      bad_parts_count = sensor.bad_parts_count
      bad_parts_counter = point_value - bad_parts_count
      if bad_parts_counter.negative?
        sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: 0))
        speed_point = 0
        delete_point(point)
        mark_processed(point, speed_point)
      end
      if @last_production_date >= @last_downtime_date # last record is a production
        hours_shifting = @current_company.working_day_hours_shifting
        time_diff = (Time.zone.parse(point['_time']) - @last_production_date).to_f / 3600
        if bad_parts_counter.zero?
          if time_diff >= @machine.downtime_threshold_in_hours # treshhold exceeded
            @last_downtime = Downtime.create(duration: time_diff, end_datetime: Time.zone.parse(point['_time']), machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime_duration = time_diff
          end
          speed_point = 0
          delete_point(point)
          mark_processed(point, speed_point)
        end

        if bad_parts_counter.positive?
          if time_diff >= @machine.downtime_threshold_in_hours # we haven't recive any point for a duration great that THREASHOLD
            # create downtime for a duration equal to time diff
            @last_downtime_date = Time.zone.parse(point['_time']) - 1.second
            @last_downtime_duration = (Time.zone.parse(point['_time']) - Time.zone.parse(point['_time']).beginning_of_day + hours_shifting.hours).to_f / 3600
            @last_downtime = Downtime.create(duration: @last_downtime_duration, end_datetime: @last_downtime_date, machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
            @last_production_date = Time.zone.parse(point['_time'])

            # create a production
            if @machine.workorders.count == 1
              workorder = Workorder.where(machine_id: @machine)[0]
              @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: @last_production_date, total_qty: bad_parts_counter, duration: 0.001, machine_id: point['machine_id'].to_i, bad_parts_last_counter_value: point_value, status: :open, quantity: 0, defective_quantity: bad_parts_counter, shift_id: @shift_id)
              workorder.update(status: 'production')
            else
              @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, total_qty: bad_parts_counter, duration: 0.001, machine_id: point['machine_id'].to_i, bad_parts_last_counter_value: point_value, status: :open, quantity: 0, defective_quantity: bad_parts_counter, shift_id: @shift_id)
            end
            sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: point_value))
            speed_point = 0
          else
            @last_production_date = Time.zone.parse(point['_time'])
            @production_duration = @last_production.duration + time_diff
            if Time.zone.parse(point['_time']) > @last_point_enddate.end_of_day + hours_shifting.hours && Shift.undeleted_shift.count.zero?
              @last_point_enddate = Time.zone.parse(point['_time']).end_of_day
              @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, duration: 0.001, machine_id: point['machine_id'], bad_parts_last_counter_value: point_value, defective_quantity: bad_parts_counter, total_qty: bad_parts_counter, status: :open, quantity: 0, shift_id: @shift_id)
              sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: point_value))
              speed_point = 0
            else
              @last_production_date = Time.zone.parse(point['_time'])
              @production_duration = @last_production.duration + time_diff
              speed_point = bad_parts_counter / time_diff
              @last_production_defective_quantity = @last_production.defective_quantity + (point_value - sensor.bad_parts_count)
              if @last_production_defective_quantity > @last_production.total_qty && @last_production.all_parts_last_counter_value != 0 # Case We exceeded the all parts counter value
                produced_quantity = 0
                @last_production.update(date: @last_production_date, duration: @production_duration, machine_id: point['machine_id'], bad_parts_last_counter_value: point_value, defective_quantity: @last_production_defective_quantity, quantity: produced_quantity, total_qty: @last_production_defective_quantity, shift_id: @shift_id)
              elsif @last_production_defective_quantity <= @last_production.total_qty && @last_production.all_parts_last_counter_value != 0 # Case We haven't exceeded the all parts counter value
                produced_quantity = @last_production.total_qty - @last_production_defective_quantity
                @last_production.update(date: @last_production_date, duration: @production_duration, machine_id: point['machine_id'], bad_parts_last_counter_value: point_value, defective_quantity: @last_production_defective_quantity, quantity: produced_quantity, shift_id: @shift_id)
              elsif @last_production.all_parts_last_counter_value.zero? # Case We are working on the logic of {Good/Bad}
                @last_production.update(date: @last_production_date, duration: @production_duration, machine_id: point['machine_id'], bad_parts_last_counter_value: point_value, defective_quantity: @last_production_defective_quantity, total_qty: @last_production.total_qty + bad_parts_counter, shift_id: @shift_id)
              end
              sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: point_value))
            end
          end
          delete_point(point)
          mark_processed(point, speed_point)
        end
      else # if last record is a downtime
        hourly_time_diff = (Time.zone.parse(point['_time']) - @last_downtime_date).to_f / 3600
        if bad_parts_counter.zero?	# If still a downtime
          hours_shifting = @current_company.working_day_hours_shifting
          if Time.zone.parse(point['_time']) > @last_point_enddate.end_of_day + hours_shifting.hours	&& Shift.undeleted_shift.count.zero?
            @last_point_enddate = Time.zone.parse(point['_time']).end_of_day
            @last_downtime_duration = (Time.zone.parse(point['_time']) - (Time.zone.parse(point['_time']).beginning_of_day + hours_shifting.hours)).to_i / 3600
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime = Downtime.create(duration: @last_downtime_duration, end_datetime: @last_downtime_date, machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
          else
            @last_downtime_duration = @last_downtime.duration + hourly_time_diff
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime.update(duration: @last_downtime_duration, end_datetime: @last_downtime_date, shift_id: @shift_id)
          end
          speed_point = 0
          delete_point(point)
          mark_processed(point, speed_point)
        end

        if bad_parts_counter.positive?	# If a production started
          @last_production_date = Time.zone.parse(point['_time'])
          speed_point = bad_parts_counter / hourly_time_diff
          if @machine.workorders.count == 1
            workorder = Workorder.where(machine_id: @machine)[0]
            @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: @last_production_date, duration: 0.001, machine_id: point['machine_id'], bad_parts_last_counter_value: point_value, defective_quantity: bad_parts_counter, total_qty: bad_parts_counter, status: :open, quantity: 0, shift_id: @shift_id)
            workorder.update(status: 'production')
          else
            @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, duration: 0.001, machine_id: point['machine_id'], bad_parts_last_counter_value: point_value, defective_quantity: bad_parts_counter, total_qty: bad_parts_counter, status: :open, quantity: 0, shift_id: @shift_id)
          end
          sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: point_value))
          delete_point(point)
          mark_processed(point, speed_point)
        end
      end
    end

    def process_all_parts(sensor, _point_value, point)
      all_parts_count = sensor.all_parts_count
      counter_diff = point['_value'] - all_parts_count

      if counter_diff.negative?	# If counter restarted
        sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: 0))
        delete_point(point)
        mark_processed(point, speed_point)
      end
      if @last_production_date >= @last_downtime_date # last record is a production
        time_diff = (Time.zone.parse(point['_time']) - @last_production_date).to_f / 3600
        if counter_diff.zero? # Counter didn't change
          if time_diff >= @machine.downtime_threshold_in_hours # treshhold exceeded
            @last_downtime = Downtime.create(duration: time_diff, end_datetime: Time.zone.parse(point['_time']), machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime_duration = time_diff
          end
          speed_point = 0
          delete_point(point)
          mark_processed(point, speed_point)
        end

        if counter_diff.positive? # Counter value has changed
          if time_diff >= @machine.downtime_threshold_in_hours # we haven't recive any point for a duration great that THREASHOLD
            # create downtime
            @last_downtime_date = Time.zone.parse(point['_time']) - 1.second
            @last_downtime_duration = time_diff
            @last_downtime = Downtime.create(duration: @last_downtime_duration, end_datetime: @last_downtime_date, machine_id: point['machine_id'], status: :open, shift_id: @shift_id)

            # create a production
            @last_production_date = Time.zone.parse(point['_time'])
            if @machine.workorders.count == 1
              workorder = Workorder.where(machine_id: @machine)[0]
              @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: @last_production_date, total_qty: counter_diff, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, quantity: counter_diff, defective_quantity: 0, all_parts_last_counter_value: counter_diff, shift_id: @shift_id)
              workorder.update(status: 'production')
            else
              @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, total_qty: counter_diff, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, quantity: counter_diff, defective_quantity: 0, all_parts_last_counter_value: counter_diff, shift_id: @shift_id)
            end
            sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: point['_value']))
            speed_point = 0
          else
            hours_shifting = @current_company.working_day_hours_shifting
            @last_production_date = Time.zone.parse(point['_time'])
            @production_duration = @last_production.duration + time_diff
            if Time.zone.parse(point['_time']) > @last_point_enddate.end_of_day + hours_shifting.hours && Shift.undeleted_shift.count.zero?
              @last_point_enddate = Time.zone.parse(point['_time']).end_of_day
              @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, total_qty: counter_diff, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, quantity: counter_diff, defective_quantity: 0, all_parts_last_counter_value: counter_diff, shift_id: @shift_id)
              sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: point['_value']))
              speed_point = 0
            else
              @last_production_date = Time.zone.parse(point['_time'])
              @production_duration = @last_production.duration + time_diff
              speed_point = counter_diff / time_diff

              # Update the production
              @all_parts_quantity = @last_production.all_parts_last_counter_value + (point['_value'] - sensor.all_parts_count)
              if @last_production.total_qty > @last_production.all_parts_last_counter_value && @last_production.quantity.zero? # case we havn't started from the 0 (All and bad parts)
                sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: @last_production.all_parts_last_counter_value))
                @last_production.update(date: @last_production_date, total_qty: @all_parts_quantity, duration: @production_duration, machine_id: point['machine_id'], all_parts_last_counter_value: @all_parts_quantity, quantity: @all_parts_quantity - @last_production.defective_quantity, shift_id: @shift_id)
              elsif @last_production.total_qty > @last_production.all_parts_last_counter_value && @last_production.defective_quantity.zero? # case we havn't started from the 0 (All and good parts)
                sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: @last_production.all_parts_last_counter_value))
                @last_production.update(date: @last_production_date, total_qty: @all_parts_quantity, duration: @production_duration, machine_id: point['machine_id'], all_parts_last_counter_value: @all_parts_quantity, defective_quantity: @all_parts_quantity - @last_production.quantity, shift_id: @shift_id)
              elsif @last_production.total_qty <= @last_production.all_parts_last_counter_value # case we started from the 0
                @last_production.update(date: @last_production_date, total_qty: @all_parts_quantity, duration: @production_duration, machine_id: point['machine_id'], quantity: @all_parts_quantity - @last_production.defective_quantity, all_parts_last_counter_value: @all_parts_quantity, shift_id: @shift_id)
              end
              sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: point['_value']))
            end
          end
          delete_point(point)
          mark_processed(point, speed_point)
        end
      else # if last record is a downtime
        hourly_time_diff = (Time.zone.parse(point['_time']) - @last_downtime_date).to_f / 3600
        if counter_diff.zero?	# If still a downtime
          hours_shifting = @current_company.working_day_hours_shifting
          if Time.zone.parse(point['_time']) > @last_point_enddate.end_of_day + hours_shifting.hours	&& Shift.undeleted_shift.count.zero?
            @last_point_enddate = Time.zone.parse(point['_time']).end_of_day
            @last_downtime_duration = (Time.zone.parse(point['_time']) - (Time.zone.parse(point['_time']).beginning_of_day + hours_shifting.hours)).to_i / 3600
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime = Downtime.create(duration: @last_downtime_duration, end_datetime: @last_downtime_date, machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
          else
            @last_downtime_duration = @last_downtime.duration + hourly_time_diff
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime.update(duration: @last_downtime_duration, end_datetime: @last_downtime_date, shift_id: @shift_id)
          end
        end
        if counter_diff.positive?	# If a production started
          @last_production_date = Time.zone.parse(point['_time'])
          speed_point = counter_diff / hourly_time_diff
          if @machine.workorders.count == 1
            workorder = Workorder.where(machine_id: @machine)[0]
            @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: @last_production_date, total_qty: counter_diff, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, quantity: counter_diff, defective_quantity: 0, all_parts_last_counter_value: counter_diff, shift_id: @shift_id)
            workorder.update(status: 'production')
          else
            @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, total_qty: counter_diff, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, quantity: counter_diff, defective_quantity: 0, all_parts_last_counter_value: counter_diff, shift_id: @shift_id)
          end
          sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: point['_value']))
          delete_point(point)
          mark_processed(point, speed_point)
        end
      end
    end

    def process_points
      sensor_ids = Sensor.pluck(:id) || []
      data.each do |point, _i|
        point_value = point['_value']
        sensor_id = point['sensor_id']
        counter_type = point['counter_type']
        unless sensor_ids.include?(sensor_id)
          Rails.logger.debug "Sensor with ID #{sensor_id} not found"
          delete_point(point)
          mark_processed(point, 0)
        end
        sensor = @machine.sensors.find(sensor_id)
        if @last_production&.shift_id == @shift_id || @last_downtime&.shift_id == @shift_id || @last_production.shift_id&.zero? || @last_downtime&.shift_id&.zero? # if we are working in the same shift
          case counter_type
          when 'good_parts' # Good parts process
            process_good_parts(sensor, point_value, point)
          when 'bad_parts' # Bad parts process
            bad_parts_process(sensor, point_value, point)
          else # All parts process
            process_all_parts(sensor, point_value, point)
          end
        else # if the shift changed or we have no shifts
          @shift_id = Shift.current&.id || 0
          last_point_date = Time.zone.parse(point['_time'])
          shift_starting_time = Shift.count.positive? ? Time.zone.parse(Shift.current&.from&.strftime('%H:%M:%S')) : Time.zone.now
          hourly_time_diff = (last_point_date - shift_starting_time).to_f / 3600
          case counter_type
          when 'good_parts' # shift changed and we have a good parts process
            good_parts_count = sensor.reload.good_parts_count
            counter_diff = point_value - good_parts_count
            if counter_diff.zero? && hourly_time_diff >= @machine.downtime_threshold_in_hours
              @last_downtime = Downtime.create(duration: hourly_time_diff, end_datetime: last_point_date, machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
            elsif counter_diff.positive?
              if hourly_time_diff >= @machine.downtime_threshold_in_hours
                @last_downtime = Downtime.create(duration: hourly_time_diff, end_datetime: last_point_date, machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
              end
              if @machine.workorders.count == 1
                workorder = Workorder.where(machine_id: @machine)[0]
                @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: point['_time'], quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @shift_id)
                workorder.update(status: 'production')
              else
                @last_production = Production.create!(number: Production.number_from_id, date: point['_time'], quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @shift_id)
              end
              sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
              speed_point = counter_diff / hourly_time_diff
            end

          when 'bad_parts' # shift changed and we have a bad parts process
            bad_parts_count = sensor.reload.bad_parts_count
            bad_parts_counter = point_value - bad_parts_count
            if bad_parts_counter.zero? && hourly_time_diff >= @machine.downtime_threshold_in_hours
              @last_downtime = Downtime.create(duration: hourly_time_diff, end_datetime: last_point_date, machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
            elsif bad_parts_counter.positive?
              if hourly_time_diff >= @machine.downtime_threshold_in_hours
                @last_downtime = Downtime.create(duration: hourly_time_diff, end_datetime: last_point_date, machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
              end
              if @machine.workorders.count == 1
                workorder = Workorder.where(machine_id: @machine)[0]
                @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: point['_time'], quantity: 0, defective_quantity: bad_parts_counter, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, bad_parts_last_counter_value: point['_value'], total_qty: bad_parts_counter, shift_id: @shift_id)
                workorder.update(status: 'production')
              else
                @last_production = Production.create!(number: Production.number_from_id, date: point['_time'], quantity: 0, defective_quantity: bad_parts_counter, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, bad_parts_last_counter_value: point['_value'], total_qty: bad_parts_counter, shift_id: @shift_id)
              end
              sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: point_value))
              speed_point = bad_parts_counter / hourly_time_diff
            end

          else # All parts shift changed
            all_parts_count = sensor.reload.all_parts_count
            counter_diff = point['_value'] - all_parts_count

            if counter_diff.zero? && hourly_time_diff >= @machine.downtime_threshold_in_hours
              @last_downtime = Downtime.create(duration: hourly_time_diff, end_datetime: last_point_date, machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
            elsif counter_diff.positive?
              if hourly_time_diff >= @machine.downtime_threshold_in_hours
                @last_downtime = Downtime.create(duration: hourly_time_diff, end_datetime: last_point_date, machine_id: point['machine_id'], status: :open, shift_id: @shift_id)
              end
              if @machine.workorders.count == 1
                workorder = Workorder.where(machine_id: @machine)[0]
                @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: point['_time'], quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, all_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @shift_id)
                workorder.update(status: 'production')
              else
                @last_production = Production.create!(number: Production.number_from_id, date: point['_time'], quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, all_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @shift_id)
              end
              sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: point_value))
              speed_point = counter_diff / hourly_time_diff
            end
          end
          delete_point(point)
          mark_processed(point, speed_point)
        end
      end
      'was proceed by process_points'
    end
  end
end
