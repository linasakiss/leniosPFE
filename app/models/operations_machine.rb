class OperationsMachine < ApplicationRecord
  belongs_to :machine
  belongs_to :operation

  delegate :product, to: :operation
  # rubocop:disable Rails/UniqueValidationWithoutIndex
  validates :machine_id, uniqueness: { scope: :operation_id }
  # rubocop:enable Rails/UniqueValidationWithoutIndex
  validates :batch_size, presence: true
  validates :batch_duration, presence: true

  scope :default, -> { find_by(default: true) }

  def unit_duration
    return batch_duration if batch_size.nil? || batch_size.zero?

    (batch_duration / batch_size)
  end

  def unit_per_minute
    return batch_duration if batch_size.nil? || batch_size.zero?

    capacity / 60
  end

  def capacity
    return batch_size if batch_duration.nil? || batch_size.zero?

    (batch_size / batch_duration).round(3)
  end

  def estimated_duration(quantity)
    return (unit_duration * quantity) + setup_time unless recurring_setup_time
    return 0 if batch_size.zero?

    ((quantity / batch_size).ceil * setup_time) + (unit_duration * quantity)
  end

  def self.smart_find(identifier)
    case identifier.to_s.downcase
    when /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/
      find_by(uuid: identifier.to_s.downcase)
    when /^\d+/
      find_by(id: identifier)
    else
      find_by(reference: identifier.to_s)
    end
  end
end
