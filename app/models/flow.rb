class Flow < Sensor
  SENSOR_TYPES = %w[good_parts bad_parts all].freeze

  store_attributes :ot_data do
    last_value Float, default: 0
    last_timestamp Float, default: 0
    total_count Float, default: 0
  end

  store_attributes :configs do
    conversion_coefficient Float, default: 1
    downtime_deadband Float, default: 0
    counter_sensor_id Integer, default: nil
  end
end
