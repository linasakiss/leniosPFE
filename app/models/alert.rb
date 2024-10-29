class Alert < ApplicationRecord
  belongs_to :alertable, polymorphic: true, inverse_of: :alerts
  has_many :notifications, as: :origin, dependent: :destroy, inverse_of: :origin

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self
    if params[:search].present?
      search_term = "%#{params[:search].strip}%"

      result = result.where('max_value::text ILIKE :search OR min_value::text ILIKE :search OR threshold::text ILIKE :search OR alert_type::text ILIKE :search', search: search_term)
    end
    result
  end
end
