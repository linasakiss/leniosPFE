class Supplier < ApplicationRecord
  include WithUUID

  has_many :buy_prices, class_name: 'Price', dependent: :destroy
  belongs_to :company, optional: true
  validates :name, presence: true
  validates :foreign_id, uniqueness: { allow_nil: true }
  validates :reference, uniqueness: { allow_blank: true }

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ilike :search OR contact_name ILIKE :search', search: "%#{params[:search].strip}%")
    end

    result
  end
end
