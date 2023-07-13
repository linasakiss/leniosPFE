class DowntimeCategory < ApplicationRecord
  validates :name, presence: true, uniqueness: true

  has_many :downtimes, dependent: :nullify
  has_many :downtime_issues, dependent: :nullify

  def self.filtred_params(params)
    result = current_scope || self

    return result if params.nil?

    result = result.where('downtime_categories.name ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?

    result
  end
end
