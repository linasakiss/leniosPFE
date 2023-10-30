class Sensor < ApplicationRecord
  include Storext.model
  store :ot_data, coder: JSON

  TYPES = %w[Sensor Counter Energy].freeze
  SENSOR_TYPES = %w[general good_parts bad_parts all].freeze
  belongs_to :machine
  validates :name, presence: true
  validates :type, presence: true, inclusion: { in: TYPES }
  validates :machine_id, presence: true, numericality: { only_integer: true }

  store_attributes :ot_data do
    bad_parts_count Float, default: 0
    all_parts_count Float, default: 0
    good_parts_count Float, default: 0
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self
    if params[:search].present?
      result = result.where('name::text ilike :search OR machine_id::text ilike :search', search: "%#{params[:search].strip}%")
    end
    result
  end
end
