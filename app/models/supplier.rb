class Supplier < ApplicationRecord
  include WithUUID

  belongs_to :company, optional: true
  validates :name, presence: true

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ilike :search', search: "%#{params[:search].strip}%")
    end

    result
  end
end
