class Area < ApplicationRecord
  has_many :machines, dependent: :nullify
  def self.filtred_params(params)
    result = current_scope || self

    return result if params.nil?

    result = result.where('areas.name ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?
    result
  end
end
