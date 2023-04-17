class OtSensorConsumer < BaseConsumer
  def topic
    '+/ot_sensor'
  end

  def execute_action(message)
    Rails.logger.info "#{self.class} has received message from #{@current_company.subdomain}: #{message}"
    Rails.logger.info '--------'

    ot_sensor = Timeseries::OtSensor.new(@current_company.subdomain)

    if ot_sensor.create(JSON.parse(message, symbolize_names: true))
      Rails.logger.info 'Data point saved'
    else
      Rails.logger.info "Failed to save data point: #{ot_sensor.errors.full_messages}"
    end
  end
end
