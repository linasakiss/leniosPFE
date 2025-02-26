class Sensor < ApplicationRecord
  include Storext.model
  store :ot_data, coder: JSON
  store :configs, coder: JSON

  TYPES = %w[Sensor Counter Flow Energy].freeze
  SENSOR_TYPES = %w[general good_parts bad_parts all].freeze
  scope :by_type, ->(type) { where(type: type) }

  belongs_to :machine
  has_many :alerts, as: :alertable, dependent: :nullify, inverse_of: :alertable
  has_many :notifications, through: :alerts
  validates :name, presence: true
  validates :type, presence: true, inclusion: { in: TYPES }
  validates :machine_id, presence: true, numericality: { only_integer: true }

  store_attributes :ot_data do
    bad_parts_count Float, default: 0
    all_parts_count Float, default: 0
    good_parts_count Float, default: 0
  end

  store_attributes :configs do
    unit String, default: ''
    cost_per_unit Float, default: 0
  end

  def check_alerts_and_notify(value, timestamp)
    alerts.each do |alert|
      # Fetch points from the threshold window: timestamp - 10 minutes to timestamp
      points_out_of_range = check_points_out_of_range(value, timestamp, alert)

      # Notify users only if all points in the 10-minute window are out of range
      notify_users(alert, value) if points_out_of_range
    end
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self
    if params[:search].present?
      result = result.where('reference::text ilike :search OR name::text ilike :search OR machine_id::text ilike :search', search: "%#{params[:search].strip}%")
    end
    result
  end

  def self.smart_find(identifier)
    case identifier.to_s.downcase
    when /^\d+/
      find_by(id: identifier)
    else
      find_by(reference: identifier.to_s)
    end
  end

  def active_alerts
    notifications.where.not(read: true)
  end

  private

  def check_points_out_of_range(current_value, timestamp, alert)
    influx_model = Timeseries::InfluxModel.new(@company_subdomain)
    # Define the time window based on the 'timestamp' sent by the sensor
    threshold = alert.threshold.minutes
    since = timestamp - threshold
    till = timestamp

    points = influx_model.where_data(since, till, { 'id' => id }) || []
    # Ensure that all points in the window are out of range, using `out_of_range?` method
    points.all? do |point|
      value = current_value || point[:v].to_f
      out_of_range?(value, alert)
    end
  end

  # Check if a single point is out of range based on alert thresholds
  # Must be either above max_value or below min_value to be considered out of range
  def out_of_range?(value, alert)
    case alert.alert_type
    when 'Max'
      value > alert.max_value
    when 'Min'
      value < alert.min_value
    when 'Min_Max'
      value > alert.max_value || value < alert.min_value
    else
      false
    end
  end

  def notify_users(alert, value)
    if alert.activated.nil?
      return if alert.activated? # Check if the alert has already been notified

      alert.notified_user_ids.compact.each do |user_id|
        user = User.find_by(id: user_id)
        next unless user

        # Create a new notification record
        Notification.create(origin: alert, message: "#{name} is out of range (Value: #{value})")

        # Send email notification
        DeviseNotificationJob.new(NotifyUserMailer, :alert_notification, user, alert, value).perform
      end

      # Mark the alert as notified after sending the email
      alert.update(activated: true)
    else
      update_alert_if_notification_read(alert.id)
    end
  end

  def update_alert_if_notification_read(alert_origin_id)
    notification = Notification.find_by(origin_type: 'Alert', origin_id: alert_origin_id)

    return unless notification.read == true

    alert = Alert.find_by(id: alert_origin_id)
    return unless alert

    alert.update(activated: nil)
    alert # Return the alert if it exists and is updated
  end
end
