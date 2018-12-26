class Customer < ApplicationRecord
  belongs_to :company
  has_many :orders, dependent: :nullify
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