class OtCountConsumer < BaseConsumer
  def topic
    '+/ot_count'
  end

  def execute_action(message)
    Rails.logger.info "#{self.class} has received message from #{@current_company.subdomain}: #{message}"
    Rails.logger.info '--------'

    ot_counter = Timeseries::OtCount.new(@current_company.subdomain)

    if ot_counter.create(JSON.parse(message, symbolize_names: true))
      Rails.logger.info 'Data point saved'
    else
      Rails.logger.info "Failed to save data point: #{ot_counter.errors.full_messages}"
    end
  end
end
