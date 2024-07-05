class Scale < ApplicationRecord
  belongs_to :machine
  validates :name, presence: true
  validates :url, presence: true
  validates :machine_id, presence: true, numericality: { only_integer: true }

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self
    if params[:search].present?
      result = result.where('name::text ilike :search', search: "%#{params[:search].strip}%")
    end
    result
  end
end
