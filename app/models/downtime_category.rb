class DowntimeCategory < ApplicationRecord
  include Storext.model

  store :data, coder: JSON

  validates :name, presence: true, uniqueness: true

  has_many :downtimes, dependent: :nullify
  has_many :downtime_issues, dependent: :nullify
  scope :unplanned, -> { where(planned: false) }
  scope :planned, -> { where(planned: true) }

  has_many :area_downtime_categories, dependent: :nullify
  has_many :areas, through: :area_downtime_categories

  store_attributes :data do
    is_maintenance Boolean, default: false
  end

  def self.filtred_params(params)
    result = current_scope || self

    return result if params.nil?

    result = result.where('downtime_categories.name ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?

    result
  end
end
