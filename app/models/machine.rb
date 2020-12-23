class Machine < ApplicationRecord
  include WithUUID

  belongs_to :company, optional: true
  has_many :workorders, dependent: :nullify
  has_many :productions, dependent: :nullify
  has_many :downtimes, dependent: :destroy

  validates :name, presence: true

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ILIKE :search OR description ILIKE :search', search: "%#{params[:search].strip}%")
    end

    result
  end
end
