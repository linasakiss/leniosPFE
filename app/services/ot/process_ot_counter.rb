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
      @last_downtime = Downtime.where(machine_id: @machine_id, micro: false).order(end_datetime: :asc).last
      @last_micro_downtime = Downtime.where(machine_id: @machine_id, micro: true).order(end_datetime: :asc).last
      @last_production_counter = @last_production&.good_parts_last_counter_value || 0
      @last_production_defective_quantity = @last_production&.bad_parts_last_counter_value || 0
      @all_parts_quantity = @last_production&.total_qty || 0
      @last_downtime_date = @last_downtime ? @last_downtime.end_datetime : Time.zone.at(0)
      @last_production_date = @last_production ? @last_production.date : Time.zone.at(0)
      @last_micro_downtime_date = @last_micro_downtime ? @last_micro_downtime&.end_datetime : Time.zone.at(0)
      @production_duration = @last_production&.duration || 0
      @last_point_enddate = @last_point_enddate || @last_production&.date || @last_downtime&.end_datetime
      @this_shift = @last_production&.shift_id || nil
      @closing_shift = false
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

      @last_production = Production.where(machine_id: @machine_id).order(date: :asc).last
      @last_downtime = Downtime.where(machine_id: @machine_id).where(micro: false).order(end_datetime: :asc).last
      if @last_production.nil? && @last_downtime.nil? && @last_micro_downtime.nil?
        process_points_without_older_records
      else
        process_points
      end
    end

    #  *** when we haven't any downtime or any production ***  #

    def process_points_without_older_records
      return if good_parts_data.length < 2 && bad_parts_data.length < 2 && all_parts_data.length < 2

      sensor_ids = Sensor.pluck(:id) || []
      data.each do |point, _i|
        sensor_id = point['sensor_id']
        next unless sensor_ids.include?(sensor_id)

        Rails.logger.debug "Sensor with ID #{sensor_id} not found"
        delete_point(point)
        mark_processed(point, 0)
      end
      if @good_parts_data&.present? && @good_parts_data.length >= 2
        process_good_parts_without_older_production
      elsif @bad_parts_data&.present? && @bad_parts_data.length >= 2
        process_bad_parts_without_older_production
      elsif @all_parts_data.present? && @good_parts_data.empty? && @bad_parts_data.empty? && @all_parts_data.length >= 2
        process_all_parts_without_older_production
      end
    end
    #  *** when we dont have any older downtimes or productions process ***  #

    def process_good_parts_without_older_production
      current_shift = check_shift_change(@good_parts_data[1]) || nil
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
          @last_production = Production.create!(
            workorder_id: workorder.id,
            user_id: User.undeleted_user.first,
            product_id: workorder.product_id,
            number: Production.number_from_id,
            date: @last_production_date,
            defective_quantity: 0,
            good_parts_initial_value: @good_parts_data[0]['_value'],
            quantity: counter_diff,
            duration: time_diff,
            machine_id: @good_parts_data[1]['machine_id'].to_i,
            status: :open,
            good_parts_last_counter_value: @good_parts_data[1]['_value'],
            total_qty: counter_diff,
            shift_id: current_shift
          )
          workorder.update(status: 'production')
        else
          @last_production = Production.create!(
            number: Production.number_from_id,
            date: @last_production_date,
            defective_quantity: 0,
            good_parts_initial_value: @good_parts_data[0]['_value'],
            quantity: counter_diff,
            duration: time_diff,
            machine_id: @good_parts_data[1]['machine_id'].to_i,
            status: :open,
            good_parts_last_counter_value: @good_parts_data[1]['_value'],
            total_qty: counter_diff,
            shift_id: current_shift
          )
        end
      else
        @last_downtime_date = Time.zone.parse(@good_parts_data[1]['_time'])
        @last_downtime_duration = time_diff
        # check to create downtime or micro
        is_micro = @machine.micro_downtime_threshold_in_hours && time_diff >= @machine.micro_downtime_threshold_in_hours && @machine.downtime_threshold_in_hours && time_diff < @machine.downtime_threshold_in_hours

        @last_downtime = Downtime.create(duration: time_diff, end_datetime: Time.zone.parse(@good_parts_data[1]['_time']), machine_id: @good_parts_data[1]['machine_id'], status: :open,
                                         micro: is_micro, shift_id: @this_shift)
        speed_point = 0
      end
      update_point_status(sensor, speed_point)
    end

    def process_bad_parts_without_older_production
      current_shift = check_shift_change(@bad_parts_data[1]) || nil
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
          @last_production = Production.create!(
            workorder_id: workorder.id,
            product_id: workorder.product_id,
            number: Production.number_from_id,
            date: @last_production_date,
            quantity: 0,
            defective_quantity: bad_parts_counter,
            duration: time_diff,
            machine_id: @bad_parts_data[1]['machine_id'].to_i,
            status: :open,
            bad_parts_last_counter_value: @last_production_defective_quantity,
            total_qty: bad_parts_counter,
            shift_id: current_shift
          )
          workorder.update(status: 'production')
        else
          @last_production = Production.create!(
            number: Production.number_from_id,
            date: @last_production_date,
            quantity: 0,
            defective_quantity: bad_parts_counter,
            duration: time_diff,
            machine_id: @bad_parts_data[1]['machine_id'].to_i,
            status: :open,
            bad_parts_last_counter_value: @last_production_defective_quantity,
            total_qty: bad_parts_counter,
            shift_id: current_shift
          )
        end
      else
        @last_downtime_duration = time_diff
        # check to create downtime or micro
        if @machine.downtime_threshold_in_hours && time_diff >= @machine.downtime_threshold_in_hours
          @last_downtime_date = Time.zone.parse(@bad_parts_data[1]['_time'])
          @last_downtime = Downtime.create(
            duration: time_diff,
            end_datetime: Time.zone.parse(@bad_parts_data[1]['_time']),
            machine_id: @bad_parts_data[1]['machine_id'],
            status: :open,
            micro: false,
            shift_id: @this_shift
          )
        elsif @machine.micro_downtime_threshold_in_hours && time_diff >= @machine.micro_downtime_threshold_in_hours
          @last_micro_downtime_date = Time.zone.parse(@bad_parts_data[1]['_time'])
          @last_micro_downtime = Downtime.create(
            duration: time_diff,
            end_datetime: Time.zone.parse(@bad_parts_data[1]['_time']),
            machine_id: @bad_parts_data[1]['machine_id'],
            status: :open,
            micro: true,
            shift_id: @this_shift
          )
        end
        speed_point = 0
      end
      update_point_status(sensor, speed_point)
    end

    def process_all_parts_without_older_production
      current_shift = check_shift_change(@all_parts_data[1]) || nil
      all_parts_counter_diff = @all_parts_data[1]['_value'] - @all_parts_data[0]['_value']
      time_diff = (Time.zone.parse(@all_parts_data[1]['_time']) - Time.zone.parse(@all_parts_data[0]['_time'])) / 3600
      sensor = @machine.sensors.find(@all_parts_data[1]['sensor_id'])
      if all_parts_counter_diff.positive?
        @last_production_date = Time.zone.parse(@all_parts_data[1]['_time'])
        @all_parts_quantity = @all_parts_data[1]['_value']
        @production_duration = time_diff
        speed_point = all_parts_counter_diff / time_diff
        @last_production = Production.create!(
          number: Production.number_from_id,
          date: @last_production_date,
          total_qty: all_parts_counter_diff,
          quantity: all_parts_counter_diff,
          duration: time_diff,
          machine_id: @all_parts_data[1]['machine_id'].to_i,
          status: :open,
          all_parts_last_counter_value: all_parts_counter_diff,
          shift_id: current_shift
        )
      else
        @last_downtime_date = Time.zone.parse(@all_parts_data[1]['_time'])
        @last_downtime_duration = time_diff
        # check to create downtime or micro
        if @machine.downtime_threshold_in_hours && time_diff >= @machine.downtime_threshold_in_hours
          @last_downtime_date = Time.zone.parse(@bad_parts_data[1]['_time'])
          @last_downtime = Downtime.create(
            duration: time_diff,
            end_datetime: Time.zone.parse(@all_parts_data[1]['_time']),
            machine_id: @all_parts_data[1]['machine_id'],
            status: :open,
            micro: false,
            shift_id: current_shift
          )
        elsif @machine.micro_downtime_threshold_in_hours && time_diff >= @machine.micro_downtime_threshold_in_hours
          @last_micro_downtime_date = Time.zone.parse(@bad_parts_data[1]['_time'])
          @last_micro_downtime = Downtime.create(
            duration: time_diff,
            end_datetime: Time.zone.parse(@all_parts_data[1]['_time']),
            machine_id: @all_parts_data[1]['machine_id'],
            status: :open,
            micro: true,
            shift_id: current_shift
          )
        end
        @last_downtime = Downtime.create(
          duration: time_diff,
          end_datetime: Time.zone.parse(@all_parts_data[1]['_time']),
          machine_id: @all_parts_data[1]['machine_id'],
          status: :open,
          shift_id: current_shift
        )
        speed_point = 0
      end
      update_point_status(sensor, speed_point)
    end

    #  *** when we have older downtimes or productions ***  #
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
        @this_shift = check_shift_change(point) || nil
        sensor = @machine.sensors.find(sensor_id)
        last_point_time = Time.zone.parse(point['_time']).strftime('%H:%M:%S')
        if Shift.undeleted_shift.any?
          shifts = Shift.undeleted_shift
          shift_start_time, shift_end_time = shift_time_bounds(shifts)

          if last_point_time > shift_end_time.strftime('%H:%M:%S') && last_point_time < shift_start_time.strftime('%H:%M:%S')
            @closing_shift = true
          end
        end
        if (@last_production&.shift_id == @this_shift || @last_downtime&.shift_id == @this_shift || @last_micro_downtime&.shift_id == @this_shift || @last_production&.shift_id&.nil? || @last_downtime&.shift_id&.nil?) && @closing_shift == false # if we are working in the same shift
          case counter_type
          when 'good_parts' # Good parts process
            process_good_parts(sensor, point_value, point)
          when 'bad_parts' # Bad parts process
            bad_parts_process(sensor, point_value, point)
          else # All parts process
            process_all_parts(sensor, point_value, point)
          end
        else # if the shift changed or we have no shifts
          shift_change(point, point_value, counter_type, sensor)
        end
      end
      'was proceed by process_points'
    end

    #  *** The rest of the process *** #

    # *** Good parts functions *** #
    def process_good_parts(sensor, point_value, point)
      good_parts_count = sensor.good_parts_count
      counter_diff = point_value - good_parts_count

      if counter_diff.negative?
        handle_negative_counter_good_parts(sensor, point)
      else
        @last_downtime_date = @last_downtime ? @last_downtime.end_datetime : Time.zone.at(0)
        handle_production_good_parts(sensor, point, point_value, counter_diff)
      end
    end

    def handle_production_good_parts(sensor, point, point_value, counter_diff)
      time_diff = if @last_micro_downtime_date > @last_production_date
                    (Time.zone.parse(point['_time']) - @last_micro_downtime_date).to_f / 3600
                  else
                    (Time.zone.parse(point['_time']) - @last_production_date).to_f / 3600
                  end
      if @last_production_date >= @last_downtime_date # && @last_production_date >= @last_micro_downtime_date # last record is a production
        handle_production_based_on_last_record(sensor, point, point_value, counter_diff, time_diff)
      else # last record is a downtime
        handle_downtime_update(sensor, point, point_value, counter_diff)
      end
    end

    def handle_production_based_on_last_record(sensor, point, point_value, counter_diff, time_diff)
      if counter_diff.zero?
        check_counter_diff_zero(point, time_diff)
      else
        handle_production_with_positive_counter_diff(sensor, point, point_value, counter_diff, time_diff)
      end
    end

    def handle_production_with_positive_counter_diff(sensor, point, point_value, counter_diff, time_diff)
      if time_diff >= @machine.downtime_threshold_in_hours || @machine.micro_downtime_threshold_in_hours && time_diff >= @machine.micro_downtime_threshold_in_hours # micro downtime or downtime threshold exceeded
        if @last_micro_downtime.present? && @last_micro_downtime_date > @last_production_date # last record is a micro downtime
          @last_micro_downtime_duration = @last_micro_downtime&.duration.to_f + time_diff
          @last_micro_downtime_date = Time.zone.parse(point['_time']) - 1.second
          @last_production_date = Time.zone.parse(point['_time'])

          if @last_micro_downtime_duration > @machine.downtime_threshold_in_hours # downtime threshold exceeded, create production
            @last_production_date = Time.zone.parse(point['_time'])
            if @machine.workorders.count == 1
              workorder = @last_production&.workorder_id ? Workorder.find(@last_production.workorder_id) : Workorder.where(machine_id: @machine)[0]
              @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: @last_production_date, quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @this_shift)
              workorder.update(status: 'production')
            else
              @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @this_shift)
            end
          else # Threshold not exceeded, update last production
            @production_duration = @last_production.duration + time_diff
            good = @last_production.quantity + counter_diff
            @last_production.update(
              date: @last_production_date,
              quantity: good,
              duration: @production_duration,
              machine_id: point['machine_id'],
              good_parts_last_counter_value: point['_value'],
              total_qty: @last_production.total_qty + counter_diff,
              shift_id: @this_shift
            )
          end
          @last_micro_downtime.update(duration: @last_micro_downtime_duration, end_datetime: @last_micro_downtime_date, shift_id: @this_shift)
        elsif time_diff >= @machine.downtime_threshold_in_hours # last record is a production
          @last_downtime_date = Time.zone.parse(point['_time']) - 1.second
          @last_downtime_duration = time_diff
          is_micro = @machine.micro_downtime_threshold_in_hours && time_diff >= @machine.micro_downtime_threshold_in_hours && @machine.downtime_threshold_in_hours && time_diff < @machine.downtime_threshold_in_hours
          @last_downtime = Downtime.create(duration: @last_downtime_duration, end_datetime: @last_downtime_date, machine_id: point['machine_id'], status: :open,
                                           micro: is_micro, shift_id: @this_shift)

          # create a production of quantity = counter_diff date = point[date]
          @last_production_date = Time.zone.parse(point['_time'])
          if @machine.workorders.count == 1
            workorder = @last_production.workorder_id ? Workorder.find(@last_production.workorder_id) : Workorder.where(machine_id: @machine)[0]
            @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: @last_production_date, quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @this_shift)
            workorder.update(status: 'production')
          else
            @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @this_shift)
          end
        elsif @machine.micro_downtime_threshold_in_hours && time_diff >= @machine.micro_downtime_threshold_in_hours # micro downtime exceeded
          @last_micro_downtime_duration = time_diff
          @last_micro_downtime = Downtime.create(
            duration: @last_micro_downtime_duration,
            end_datetime: Time.zone.parse(point['_time']),
            machine_id: point['machine_id'],
            status: :open,
            micro: true,
            shift_id: @this_shift
          )
          @production_duration = @last_production.duration + time_diff
          good = @last_production.quantity + counter_diff
          @last_production.update(
            date: @last_production_date,
            quantity: good,
            duration: @production_duration,
            machine_id: point['machine_id'],
            good_parts_last_counter_value: point['_value'],
            total_qty: @last_production.total_qty + counter_diff,
            shift_id: @this_shift
          )
        end
        sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
        speed_point = 0
        delete_point_and_mark_processed(point, speed_point)
      else
        update_existing_production(sensor, point, point_value, counter_diff, time_diff)
      end
    end

    def update_existing_production(sensor, point, point_value, counter_diff, time_diff)
      @last_production_date = Time.zone.parse(point['_time'])
      @production_duration += time_diff
      speed_point = counter_diff / time_diff
      good = @last_production.quantity + counter_diff
      if @machine.micro_downtime_threshold_in_hours && time_diff >= @machine.micro_downtime_threshold_in_hours # micro threshold exceeded
        @last_micro_downtime_date = Time.zone.parse(point['_time'])

        if @last_micro_downtime.present? && @last_micro_downtime_date > @lats_production_date
          @last_miro_downtime_duration = @last_micro_downtime&.duration.to_f + time_diff
          @last_micro_downtime.update(duration: @last_miro_downtime_duration, end_datetime: @last_micro_downtime_date, shift_id: @this_shift)
        elsif time_diff >= @machine.micro_downtime_threshold_in_hours
          @last_micro_downtime_duration = time_diff
          @last_micro_downtime = Downtime.create(
            duration: @last_micro_downtime_duration,
            end_datetime: @last_micro_downtime_date,
            machine_id: point['machine_id'],
            status: :open,
            micro: true,
            shift_id: @this_shift
          )
        end
      end
      if @last_production.good_parts_initial_value.zero?
        @last_production_quantity = (point_value - sensor.good_parts_count)
        @last_production.good_parts_initial_value = sensor.good_parts_count
      else
        @last_production_quantity = (point_value - @last_production.good_parts_initial_value)
      end

      if @last_production_quantity > @last_production.total_qty && @last_production.all_parts_last_counter_value != 0
        bad_parts = 0
        @last_production.update(
          date: @last_production_date,
          quantity: @last_production_quantity,
          defective_quantity: bad_parts,
          duration: @production_duration,
          machine_id: point['machine_id'],
          good_parts_last_counter_value: @last_production_quantity,
          total_qty: @last_production_quantity,
          shift_id: @this_shift
        )
      elsif @last_production_quantity <= @last_production.total_qty && @last_production.all_parts_last_counter_value != 0
        bad_parts = @last_production.total_qty - @last_production_quantity
        @last_production.update(
          date: @last_production_date,
          quantity: @last_production_quantity,
          defective_quantity: bad_parts,
          duration: @production_duration,
          machine_id: point['machine_id'],
          good_parts_last_counter_value: @last_production_quantity,
          shift_id: @this_shift
        )
      elsif @last_production.all_parts_last_counter_value.zero?
        @last_production.update(
          date: @last_production_date,
          quantity: good,
          duration: @production_duration,
          machine_id: point['machine_id'],
          good_parts_last_counter_value: point['_value'],
          total_qty: @last_production.total_qty + counter_diff,
          shift_id: @this_shift
        )
      end
      sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
      delete_point_and_mark_processed(point, speed_point)
    end

    # *** end of Good parts functions *** #

    # *** Bad parts functions *** #
    def bad_parts_process(sensor, point_value, point)
      bad_parts_count = sensor.bad_parts_count
      bad_parts_counter = point_value - bad_parts_count

      if bad_parts_counter.negative?
        handle_negative_counter_bad_parts(sensor, point)
      elsif @last_production_date >= @last_downtime_date # last record is a production
        @last_downtime_date = @last_downtime ? @last_downtime.end_datetime : Time.zone.at(0)
        handle_production_based_on_last_record_bad_parts(sensor, point, point_value, bad_parts_counter)
      else # last record is a downtime
        handle_downtime_update(sensor, point, point_value, bad_parts_counter)
      end
    end

    def handle_production_based_on_last_record_bad_parts(sensor, point, point_value, bad_parts_counter)
      time_diff = calculate_time_difference(point['_time'], @last_production_date)

      if bad_parts_counter.zero?
        handle_production_with_zero_bad_parts(bad_parts_counter, point, time_diff)
      else
        handle_production_with_positive_bad_parts(sensor, point, point_value, bad_parts_counter, time_diff)
      end
    end

    def handle_production_with_zero_bad_parts(_bad_parts_counter, point, time_diff)
      check_counter_diff_zero(point, time_diff)
    end

    def handle_production_with_positive_bad_parts(sensor, point, point_value, bad_parts_counter, time_diff)
      if time_diff >= @machine.downtime_threshold_in_hours || @machine.micro_downtime_threshold_in_hours && time_diff >= @machine.micro_downtime_threshold_in_hours
        @last_downtime_date = Time.zone.parse(point['_time']) - 1.second
        @last_downtime_duration = time_diff
        @last_downtime = Downtime.create(duration: @last_downtime_duration, end_datetime: @last_downtime_date, machine_id: point['machine_id'], status: :open, shift_id: @this_shift)
        @last_production_date = Time.zone.parse(point['_time'])

        # create a production
        if @machine.workorders.count == 1
          workorder = Workorder.where(machine_id: @machine)[0]
          @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: @last_production_date, total_qty: bad_parts_counter, duration: 0.001, machine_id: point['machine_id'].to_i, bad_parts_last_counter_value: point_value, status: :open, quantity: 0, defective_quantity: bad_parts_counter, shift_id: @this_shift)
          workorder.update(status: 'production')
        else
          @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, total_qty: bad_parts_counter, duration: 0.001, machine_id: point['machine_id'].to_i, bad_parts_last_counter_value: point_value, status: :open, quantity: 0, defective_quantity: bad_parts_counter, shift_id: @this_shift)
        end
        sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: point_value))
        speed_point = 0
        delete_point_and_mark_processed(point, speed_point)
      else
        update_existing_production_for_bad_parts(sensor, point, point_value, bad_parts_counter, time_diff)
      end
    end

    def update_existing_production_for_bad_parts(sensor, point, point_value, bad_parts_counter, time_diff)
      @last_production_date = Time.zone.parse(point['_time'])
      @production_duration = @last_production.duration + time_diff
      speed_point = bad_parts_counter / time_diff

      @last_production_defective_quantity = @last_production.defective_quantity + (point_value - sensor.bad_parts_count)

      if @last_production_defective_quantity > @last_production.total_qty && @last_production.all_parts_last_counter_value != 0
        # Case: We exceeded the all parts counter value
        produced_quantity = 0
        @last_production.update(
          date: @last_production_date,
          duration: @production_duration,
          machine_id: point['machine_id'],
          bad_parts_last_counter_value: point_value,
          defective_quantity: @last_production_defective_quantity,
          quantity: produced_quantity,
          total_qty: @last_production_defective_quantity,
          shift_id: @this_shift
        )
      elsif @last_production_defective_quantity <= @last_production.total_qty && @last_production.all_parts_last_counter_value != 0
        # Case: We haven't exceeded the all parts counter value
        produced_quantity = @last_production.total_qty - @last_production_defective_quantity
        @last_production.update(
          date: @last_production_date,
          duration: @production_duration,
          machine_id: point['machine_id'],
          bad_parts_last_counter_value: point_value,
          defective_quantity: @last_production_defective_quantity,
          quantity: produced_quantity,
          shift_id: @this_shift
        )
      elsif @last_production.all_parts_last_counter_value.zero?
        # Case: We are working on the logic of {Good/Bad}
        @last_production.update(
          date: @last_production_date,
          duration: @production_duration,
          machine_id: point['machine_id'],
          bad_parts_last_counter_value: point_value,
          defective_quantity: @last_production_defective_quantity,
          total_qty: @last_production.total_qty + bad_parts_counter,
          shift_id: @this_shift
        )
      end

      sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: point_value))
      delete_point_and_mark_processed(point, speed_point)
    end
    # *** end of bad parts functions *** #

    # *** All parts functions *** #
    def process_all_parts(sensor, point_value, point)
      all_parts_count = sensor.all_parts_count
      all_parts_counter_diff = point_value - all_parts_count

      if all_parts_counter_diff.negative?
        handle_negative_counter_all_parts(sensor, point, :all)
      elsif @last_production_date >= @last_downtime_date
        @last_downtime_date = @last_downtime ? @last_downtime.end_datetime : @last_production&.date
        handle_production_based_on_last_record_all_parts(sensor, point, point_value, all_parts_counter_diff)
      else
        handle_downtime_update(sensor, point, point_value, all_parts_counter_diff)
      end
    end

    def handle_production_based_on_last_record_all_parts(sensor, point, point_value, all_parts_counter_diff)
      time_diff = calculate_time_difference(point['_time'], @last_production_date)

      if all_parts_counter_diff.zero?
        check_counter_diff_zero(point, time_diff)
      elsif all_parts_counter_diff.positive?
        handle_production_with_positive_all_parts(sensor, point, point_value, all_parts_counter_diff, time_diff)
      end
    end

    def handle_production_with_positive_all_parts(sensor, point, _point_value, all_parts_counter_diff, time_diff)
      if time_diff >= @machine.downtime_threshold_in_hours || @machine.micro_downtime_threshold_in_hours && time_diff >= @machine.micro_downtime_threshold_in_hours
        create_downtime_and_production_all_parts(sensor, point, time_diff)
      else
        update_existing_production_for_all_parts(sensor, point, all_parts_counter_diff, time_diff)
      end
    end

    def create_downtime_and_production_all_parts(sensor, point, time_diff)
      # create downtime
      @last_downtime_date = Time.zone.parse(point['_time']) - 1.second
      @last_downtime_duration = time_diff
      # check to create downtime or micro
      is_micro = @machine.micro_downtime_threshold_in_hours && time_diff >= @machine.micro_downtime_threshold_in_hours && @machine.downtime_threshold_in_hours && time_diff < @machine.downtime_threshold_in_hours
      @last_downtime = Downtime.create(
        duration: @last_downtime_duration,
        end_datetime: @last_downtime_date,
        machine_id: point['machine_id'],
        status: :open,
        micro: is_micro,
        shift_id: @this_shift
      )

      # create a production
      @last_production_date = Time.zone.parse(point['_time'])
      if @machine.workorders.count == 1
        workorder = Workorder.where(machine_id: @machine)[0]
        @last_production = Production.create!(
          workorder_id: workorder.id,
          product_id: workorder.product_id,
          number: Production.number_from_id,
          date: @last_production_date,
          total_qty: counter_diff,
          duration: 0.001,
          machine_id: point['machine_id'].to_i,
          status: :open,
          quantity: counter_diff,
          defective_quantity: 0,
          all_parts_last_counter_value: counter_diff,
          shift_id: @this_shift
        )
        workorder.update(status: 'production')
      else
        @last_production = Production.create!(
          number: Production.number_from_id,
          date: @last_production_date,
          total_qty: counter_diff,
          duration: 0.001,
          machine_id: point['machine_id'].to_i,
          status: :open, quantity: counter_diff,
          defective_quantity: 0,
          all_parts_last_counter_value: counter_diff,
          shift_id: @this_shift
        )
      end
      sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: point['_value']))
      speed_point = 0
      delete_point_and_mark_processed(point, speed_point)
    end

    def update_existing_production_for_all_parts(sensor, point, all_parts_counter_diff, time_diff)
      @last_production_date = Time.zone.parse(point['_time'])
      @production_duration = @last_production.duration + time_diff
      speed_point = all_parts_counter_diff / time_diff

      # Update the production
      @all_parts_quantity = @last_production.all_parts_last_counter_value + (point['_value'] - sensor.all_parts_count)
      if @last_production.total_qty > @last_production.all_parts_last_counter_value && @last_production.quantity.zero? # case we havn't started from the 0 (All and bad parts)
        sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: @last_production.all_parts_last_counter_value))
        @last_production.update(
          date: @last_production_date,
          total_qty: @all_parts_quantity,
          duration: @production_duration,
          machine_id: point['machine_id'],
          all_parts_last_counter_value: @all_parts_quantity,
          quantity: @all_parts_quantity - @last_production.defective_quantity,
          shift_id: @this_shift
        )
      elsif @last_production.total_qty > @last_production.all_parts_last_counter_value && @last_production.defective_quantity.zero? # case we havn't started from the 0 (All and good parts)
        sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: @last_production.all_parts_last_counter_value))
        @last_production.update(
          date: @last_production_date,
          total_qty: @all_parts_quantity,
          duration: @production_duration,
          machine_id: point['machine_id'],
          all_parts_last_counter_value: @all_parts_quantity,
          defective_quantity: @all_parts_quantity - @last_production.quantity,
          shift_id: @this_shift
        )
      elsif @last_production.total_qty <= @last_production.all_parts_last_counter_value # case we started from the 0
        @last_production.update(
          date: @last_production_date,
          total_qty: @all_parts_quantity,
          duration: @production_duration,
          machine_id: point['machine_id'],
          quantity: @all_parts_quantity - @last_production.defective_quantity,
          all_parts_last_counter_value: @all_parts_quantity,
          shift_id: @this_shift
        )
      end
      sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: point['_value']))
      delete_point_and_mark_processed(point, speed_point)
    end
    # *** end of all parts functions *** #

    # *** commun functions *** #

    def shift_time_bounds(shifts)
      earliest_start = shifts.min_by(&:from)&.from
      latest_end     = shifts.max_by(&:to)&.to
      [earliest_start, latest_end]
    end

    def check_shift_change(point)
      point_timestamp = Time.zone.parse(point['_time'])
      point_time_of_day = Tod::TimeOfDay.new(point_timestamp.hour, point_timestamp.min)

      Shift.undeleted_shift.each do |shift|
        shift_start_time = shift.tod_from
        shift_end_time = shift.tod_to

        if shift_start_time > shift_end_time
          if point_time_of_day >= shift_start_time || point_time_of_day < shift_end_time
            return shift.id
          end
        elsif point_time_of_day.between?(shift_start_time, shift_end_time)

          return shift.id
        end
      end

      nil
    end

    def check_counter_diff_zero(point, time_diff)
      if @last_production_date >= @last_downtime_date && @last_production_date >= @last_micro_downtime_date # last record is a production
        if @machine.micro_downtime_threshold_in_hours && time_diff >= @machine.micro_downtime_threshold_in_hours || time_diff >= @machine.downtime_threshold_in_hours # micro or downtime treshhold exceeded
          if @machine.downtime_threshold_in_hours && time_diff >= @machine.downtime_threshold_in_hours # downtime treshhold exceeded
            @last_downtime_date = Time.zone.parse(point['_time'])
            @last_downtime = Downtime.create(
              duration: time_diff,
              end_datetime: Time.zone.parse(point['_time']),
              machine_id: point['machine_id'],
              status: :open,
              micro: false,
              shift_id: @this_shift
            )
          # elsif micro threshold is exceeded
          elsif @machine.micro_downtime_threshold_in_hours && time_diff >= @machine.micro_downtime_threshold_in_hours # micro downtime treshhold exceeded
            if @last_micro_downtime.present? && @last_micro_downtime_date > @last_production_date # last record is a micro
              @last_miro_downtime_duration = @last_micro_downtime&.duration.to_f + time_diff
              @last_micro_downtime.update(duration: @last_miro_downtime_duration, end_datetime: @last_micro_downtime_date, shift_id: @this_shift)
            else # last record is a production
              @last_micro_downtime_date = Time.zone.parse(point['_time'])
              @last_micro_downtime = Downtime.create(
                duration: time_diff,
                end_datetime: Time.zone.parse(point['_time']),
                machine_id: point['machine_id'],
                status: :open,
                micro: true,
                shift_id: @this_shift
              )
            end
          end
        end
        @last_downtime_date = Time.zone.parse(point['_time'])
        @last_downtime_duration = time_diff
      else # last record is a micro or a downtime
        if @last_downtime_date > @last_micro_downtime_date # last record is a downtime
          @last_reccord = @last_downtime
          @last_downtime_date = Time.zone.parse(point['_time'])
        else # last record is a micro
          @last_reccord = @last_micro_downtime
          @last_micro_downtime_date = Time.zone.parse(point['_time'])
        end
        @last_downtime_reccord_date = Time.zone.parse(point['_time'])
        hourly_time_diff = (Time.zone.parse(point['_time']) - @last_reccord.end_datetime).to_f / 3600
        @last_downtime_reccord_duration = @last_reccord.duration + hourly_time_diff

        @last_reccord.update(duration: @last_downtime_reccord_duration, end_datetime: @last_downtime_reccord_date, shift_id: @this_shift)
        speed_point = 0
        delete_point_and_mark_processed(point, speed_point)
      end
      speed_point = 0
      delete_point_and_mark_processed(point, speed_point)
    end

    def handle_negative_counter_good_parts(sensor, point)
      @last_production_date = Time.zone.parse(point['_time'])
      @last_production = Production.create!(
        number: Production.number_from_id,
        date: @last_production_date,
        quantity: point['_value'].to_i,
        defective_quantity: 0,
        duration: 0.001,
        machine_id: point['machine_id'].to_i,
        status: :open,
        good_parts_last_counter_value: point['_value'].to_i,
        total_qty: point['_value'].to_i,
        shift_id: @this_shift
      )

      sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point['_value'].to_i))

      speed_point = 0
      delete_point_and_mark_processed(point, speed_point)
    end

    def handle_negative_counter_bad_parts(sensor, point)
      sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: 0))

      speed_point = 0
      delete_point_and_mark_processed(point, speed_point)
    end

    def handle_negative_counter_all_parts_parts(sensor, point)
      sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: 0))

      speed_point = 0
      delete_point_and_mark_processed(point, speed_point)
    end

    def handle_downtime_update(sensor, point, point_value, counter_diff)
      hourly_time_diff = (Time.zone.parse(point['_time']) - @last_downtime_date).to_f / 3600
      if counter_diff.zero?	# If still a downtime
        if @last_downtime_date > @last_micro_downtime_date # last record is a downtime
          @last_reccord = @last_downtime
          @last_downtime_date = Time.zone.parse(point['_time'])
        else # last record is a micro
          @last_reccord = @last_micro_downtime
          @last_micro_downtime_date = Time.zone.parse(point['_time'])
        end
        @last_downtime_reccord_date = Time.zone.parse(point['_time'])
        hourly_time_diff = (Time.zone.parse(point['_time']) - @last_reccord.end_datetime).to_f / 3600
        @last_downtime_reccord_duration = @last_reccord.duration + hourly_time_diff

        @last_reccord.update(duration: @last_downtime_reccord_duration, end_datetime: @last_downtime_reccord_date, shift_id: @this_shift)
        speed_point = 0
        delete_point(point)
        mark_processed(point, speed_point)
      end

      return unless counter_diff.positive?	# If a production started

      @last_production_date = Time.zone.parse(point['_time'])
      speed_point = counter_diff / hourly_time_diff
      # **** NEED ENHANCEMENT ****
      # total_shifts = Shift.undeleted_shift.present? ? Shift.undeleted_shift.count : 1
      # if @machine.downtimes.open.any? && @machine.downtimes.open.count > total_shifts
      #   global_downtime_process(point)
      # end
      if @machine.workorders.count == 1
        workorder = Workorder.where(machine_id: @machine)[0]
        @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: @last_production_date, quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @this_shift)
        workorder.update(status: 'production')
      else
        @last_production = Production.create!(number: Production.number_from_id, date: @last_production_date, quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @this_shift)
      end
      sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
      delete_point(point)
      mark_processed(point, speed_point)
    end

    def delete_point_and_mark_processed(point, speed_point)
      delete_point(point)
      mark_processed(point, speed_point)
    end

    def calculate_time_difference(current_time, last_time)
      (Time.zone.parse(current_time) - last_time).to_f / 3600
    end

    def create_downtime(end_datetime, duration, machine_id)
      @last_downtime = Downtime.create(
        duration: duration,
        end_datetime: end_datetime,
        machine_id: machine_id,
        status: :open,
        shift_id: @this_shift
      )
    end

    def create_production(sensor, point, point_value, quantity, speed_point)
      if @machine.workorders.count == 1
        workorder = Workorder.where(machine_id: @machine)[0]

        @last_production = Production.create!(
          workorder_id: workorder.id,
          product_id: workorder.product_id,
          number: Production.number_from_id,
          date: @last_production_date,
          quantity: quantity,
          defective_quantity: 0,
          duration: 0.001,
          machine_id: point['machine_id'].to_i,
          status: :open,
          good_parts_last_counter_value: point['_value'],
          total_qty: quantity,
          shift_id: @this_shift
        )
        workorder.update(status: 'production')
      else

        @last_production = Production.create!(
          number: Production.number_from_id,
          date: @last_production_date,
          quantity: quantity,
          defective_quantity: 0,
          duration: 0.001,
          machine_id: point['machine_id'].to_i,
          status: :open,
          good_parts_last_counter_value: point['_value'],
          total_qty: quantity,
          shift_id: @this_shift
        )
      end
      sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
      delete_point_and_mark_processed(point, speed_point)
    end

    def update_point_status(sensor, speed_point)
      if @good_parts_data.present? && @good_parts_data.length >= 2
        sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: @good_parts_data[1]['_value']))
        delete_point(@good_parts_data[0])
        mark_processed(@good_parts_data[0], speed_point)
        delete_point(@good_parts_data[1])
        mark_processed(@good_parts_data[1], speed_point)
      elsif @bad_parts_data.length >= 2 && @bad_parts_data.present?
        sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: @bad_parts_data[1]['_value']))
        delete_point(@bad_parts_data[0])
        mark_processed(@bad_parts_data[0], speed_point)
        delete_point(@bad_parts_data[1])
        mark_processed(@bad_parts_data[1], speed_point)
      elsif @all_parts_data.present? && @good_parts_data.empty? && @bad_parts_data.empty? && @all_parts_data.length >= 2
        sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: @all_parts_data[1]['_value']))
        delete_point(@all_parts_data[0])
        mark_processed(@all_parts_data[0], speed_point)
        delete_point(@all_parts_data[1])
        mark_processed(@all_parts_data[1], speed_point)
      end
    end

    # *** end of commun functions *** #
    def shift_change(point, point_value, counter_type, sensor)
      last_point_date = Time.zone.parse(point['_time']).strftime('%H:%M:%S')
      shift_starting_time = !@this_shift.nil? ? Shift.find(@this_shift).from.strftime('%H:%M:%S') : Shift.last.to.strftime('%H:%M:%S')
      hourly_time_diff = ((Time.zone.parse(last_point_date) - Time.zone.parse(shift_starting_time)).to_f / 3600).abs
      if @current_company.out_of_shift_feature && @closing_shift == true
        case counter_type
        when 'good_parts' # shift changed and we have a good parts process # closing shift and we have a good parts process
          good_parts_count = sensor.reload.bad_parts_count
          counter_diff = point_value - good_parts_count
          if counter_diff.zero?
            speed_point = counter_diff / hourly_time_diff
            delete_point_and_mark_processed(point, speed_point)
          elsif counter_diff.positive? && @last_production.shift_id != @this_shift
            if @machine.workorders.count == 1
              workorder = Workorder.where(machine_id: @machine)[0]
              @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: point['_time'], quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: nil)
              workorder.update(status: 'production')
            else
              @last_production = Production.create!(number: Production.number_from_id, date: point['_time'], quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: nil)
            end
            sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
          else
            @last_production.update!(date: last_point_date, quantity: @last_production.quantity + counter_diff, duration: @last_production.duration + hourly_time_diff, machine_id: point['machine_id'], good_parts_last_counter_value: point['_value'], total_qty: @last_production.total_qty + counter_diff, shift_id: nil)
            sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
          end
          sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
        when 'bad_parts' # shift changed and we have a bad parts process
          bad_parts_count = sensor.reload.good_parts_count
          bad_parts_counter = point_value - bad_parts_count
          if bad_parts_counter.zero?
            speed_point = bad_parts_counter / hourly_time_diff
            delete_point_and_mark_processed(point, speed_point)
          elsif counter_diff.positive? && @last_production.shift_id != @this_shift
            if @machine.workorders.count == 1
              workorder = Workorder.where(machine_id: @machine)[0]
              @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: point['_time'], quantity: 0, defective_quantity: bad_parts_counter, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, bad_parts_last_counter_value: point['_value'], total_qty: bad_parts_counter, shift_id: nil)
              workorder.update(status: 'production')
            else
              @last_production = Production.create!(number: Production.number_from_id, date: point['_time'], quantity: 0, defective_quantity: bad_parts_counter, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, bad_parts_last_counter_value: point['_value'], total_qty: bad_parts_counter, shift_id: nil)
            end
            sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: point_value))
          else
            @last_production.update!(date: last_point_date, quantity: @last_production.quantity + counter_diff, duration: @last_production.duration + hourly_time_diff, machine_id: point['machine_id'], good_parts_last_counter_value: point['_value'], total_qty: @last_production.total_qty + counter_diff, shift_id: nil)
            sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: point_value))
          end
          sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: point_value))
        else # All parts shift changed
          all_parts_count = sensor.reload.all_parts_count
          counter_diff = point['_value'] - all_parts_count
          if counter_diff.zero?
            speed_point = counter_diff / hourly_time_diff
            delete_point_and_mark_processed(point, speed_point)
          elsif counter_diff.positive? && @last_production.shift_id != @this_shift
            if @machine.workorders.count == 1
              workorder = Workorder.where(machine_id: @machine)[0]
              @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: point['_time'], quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, all_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: nil)
              workorder.update(status: 'production')
            else
              @last_production = Production.create!(number: Production.number_from_id, date: point['_time'], machine_id: point['machine_id'], quantity: counter_diff, defective_quantity: 0, duration: 0.001, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: nil)
            end
            sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: point_value))
          else
            @last_production.update!(date: last_point_date, quantity: @last_production.quantity + counter_diff, duration: @last_production.duration + hourly_time_diff, machine_id: point['machine_id'], good_parts_last_counter_value: point['_value'], total_qty: @last_production.total_qty + counter_diff, shift_id: nil)
            sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: point_value))
          end
          sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: point_value))
        end
      else
        case counter_type
        when 'good_parts' # shift changed and we have a good parts process
          good_parts_count = sensor.reload.good_parts_count
          counter_diff = point_value - good_parts_count
          if counter_diff.zero?
            @last_downtime = Downtime.create(duration: hourly_time_diff, end_datetime: last_point_date, machine_id: point['machine_id'], status: :open, shift_id: @this_shift)
          elsif counter_diff.positive?
            if hourly_time_diff >= @machine.downtime_threshold_in_hours || hourly_time_diff >= @machine.micro_downtime_threshold_in_hours
              @last_downtime = Downtime.create(duration: hourly_time_diff, end_datetime: last_point_date, machine_id: point['machine_id'], status: :open, shift_id: @this_shift)
            end
            if @machine.workorders.count == 1
              workorder = Workorder.where(machine_id: @machine)[0]
              @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: point['_time'], quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, good_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @this_shift)
              workorder.update(status: 'production')
            else
              @last_production = Production.create!(number: Production.number_from_id, date: point['_time'], quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, all_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: nil)
            end
            sensor.update_column(:ot_data, sensor.ot_data.merge(good_parts_count: point_value))
            speed_point = counter_diff / hourly_time_diff
          end
        when 'bad_parts' # shift changed and we have a bad parts process
          bad_parts_count = sensor.reload.bad_parts_count
          bad_parts_counter = point_value - bad_parts_count
          if bad_parts_counter.zero?
            @last_downtime = Downtime.create(duration: hourly_time_diff, end_datetime: last_point_date, machine_id: point['machine_id'], status: :open, shift_id: @this_shift)
          elsif bad_parts_counter.positive?
            if hourly_time_diff >= @machine.downtime_threshold_in_hours || time_diff >= @machine.micro_downtime_threshold_in_hours
              @last_downtime = Downtime.create(duration: hourly_time_diff, end_datetime: last_point_date, machine_id: point['machine_id'], status: :open, shift_id: @this_shift)
            end
            if @machine.workorders.count == 1
              workorder = Workorder.where(machine_id: @machine)[0]
              @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: point['_time'], quantity: 0, defective_quantity: bad_parts_counter, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, bad_parts_last_counter_value: point['_value'], total_qty: bad_parts_counter, shift_id: @this_shift)
              workorder.update(status: 'production')
            else
              @last_production = Production.create!(number: Production.number_from_id, date: point['_time'], quantity: 0, defective_quantity: bad_parts_counter, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, bad_parts_last_counter_value: point['_value'], total_qty: bad_parts_counter, shift_id: @this_shift)
            end
            sensor.update_column(:ot_data, sensor.ot_data.merge(bad_parts_count: point_value))
            speed_point = bad_parts_counter / hourly_time_diff
          end

        else # All parts shift changed
          all_parts_count = sensor.reload.all_parts_count
          counter_diff = point['_value'] - all_parts_count

          if counter_diff.zero?
            @last_downtime = Downtime.create(duration: hourly_time_diff, end_datetime: last_point_date, machine_id: point['machine_id'], status: :open, shift_id: @this_shift)
          elsif counter_diff.positive?
            if hourly_time_diff >= @machine.downtime_threshold_in_hours || time_diff >= @machine.micro_downtime_threshold_in_hours
              @last_downtime = Downtime.create(duration: hourly_time_diff, end_datetime: last_point_date, machine_id: point['machine_id'], status: :open, shift_id: @this_shift)
            end
            if @machine.workorders.count == 1
              workorder = Workorder.where(machine_id: @machine)[0]
              @last_production = Production.create!(workorder_id: workorder.id, product_id: workorder.product_id, number: Production.number_from_id, date: point['_time'], quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, all_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @this_shift)
              workorder.update(status: 'production')
            else
              @last_production = Production.create!(number: Production.number_from_id, date: point['_time'], quantity: counter_diff, defective_quantity: 0, duration: 0.001, machine_id: point['machine_id'].to_i, status: :open, all_parts_last_counter_value: point['_value'], total_qty: counter_diff, shift_id: @this_shift)
            end
            sensor.update_column(:ot_data, sensor.ot_data.merge(all_parts_count: point_value))
            speed_point = counter_diff / hourly_time_diff
          end
        end
        delete_point_and_mark_processed(point, speed_point)
      end
    end
  end
end
