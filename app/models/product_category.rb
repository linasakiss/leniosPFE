class ProductCategory < ApplicationRecord

  validates :name, presence: true
  validates :name, uniqueness: {  message: "La Catégorie existe deja" }

  has_many :products, dependent: :nullify

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ilike :search', search: "%#{params[:search].strip}%")
    end

    result
  end
end
