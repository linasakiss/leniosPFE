class OperationsMachine < ApplicationRecord
  belongs_to :machine
  belongs_to :operation

  validates :machine_id, uniqueness: { scope: :operation_id }  # rubocop:disable Rails/UniqueValidationWithoutIndex

  scope :default, -> { find_by(default: true) }

  def speed
    batch_duration / batch_size
  end
end
