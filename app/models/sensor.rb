class Sensor < ApplicationRecord
  TYPES = %w[Sensor Counter Energy].freeze
  SENSOR_TYPES = %w[general good_parts bad_parts all].freeze

  validates :name, presence: true
  validates :type, presence: true, inclusion: { in: TYPES }
  validates :machine_id, presence: true, numericality: { only_integer: true }
end
