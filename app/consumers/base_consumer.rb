class BaseConsumer
  def initialize
    # @client = MQTT::Client.connect('143.244.206.51', 8883, ssl: true)
    Rails.logger.info "#{self.class} is Initialized"
  end

  def run
    # @client.subscribe(topic)

    # @client.get do |topic, message|
    #   Rails.logger.info '-------'
    #   Rails.logger.info "Received message on topic #{topic}: #{message}"
    #   Rails.logger.info '-------'

    #   subdomain = topic.split('/').first
    #   @current_company = Company.find_by(subdomain: subdomain)

    #   Apartment::Tenant.switch(subdomain) do
    #     execute_action(message)
    #   end
    # end
  end

  def topic
    'undefined'
  end

  def execute_action(message)
    Rails.logger.info "#{message}: from base consumer"
  end
end
