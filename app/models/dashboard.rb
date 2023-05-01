class Dashboard < ApplicationRecord
  has_many :panels, dependent: :destroy

  validates :name, presence: true

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self
    result = result.where('name ILIKE :search ', search: "%#{params[:search].strip}%") if params[:search].present?
    result
  end
end
