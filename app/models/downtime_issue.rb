class DowntimeIssue < ApplicationRecord
  validates :name, presence: true, unless: ->(downtime_issue) { downtime_issue.slug.present? }
  validates :name, uniqueness: { message: :exists_already }, unless: ->(downtime_issue) { downtime_issue.slug.present? }

  enum oee_type: { affecting_availability: 0, affecting_performance: 1 }
  belongs_to :downtime_category, optional: true
  has_many :downtimes, dependent: :nullify

  def safe_name
    translated_slug = slug.present? ? I18n.t("defaults.downtime_issues.#{slug}") : nil
    name.presence || translated_slug
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self
    if params[:search].present?
      result = result.where('name ilike :search OR slug ilike :search', search: "%#{params[:search].strip}%")
    end
    result
  end
end
