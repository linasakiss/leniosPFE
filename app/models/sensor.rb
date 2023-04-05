class Sensor < ApplicationRecord
  TYPES = %w[Sensor Counter Energy].freeze
  SENSOR_TYPES = %w[general good_parts bad_parts all].freeze
end
