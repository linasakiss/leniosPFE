class Warehouse < ApplicationRecord
  include WithUUID

  has_many :transactions, dependent: :destroy
  has_many :delivery_notes, dependent: :destroy
  has_many :warehouses_products, dependent: :destroy
  validates :name, presence: true
  has_many :products, through: :warehouses_products

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ILIKE :search OR description ILIKE :search', search: "%#{params[:search].strip}%")
    end

    result
  end
end
