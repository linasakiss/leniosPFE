class Customer < ApplicationRecord
  include WithUUID

  belongs_to :company, optional: true
  has_many :orders, dependent: :nullify
  has_one :portal, foreign_key: :supplier_customer_id, inverse_of: :supplier_customer, dependent: :destroy
  validates :name, presence: true

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ilike :search OR contact_name ilike :search OR email ilike :search', search: "%#{params[:search].strip}%")
    end

    result
  end
end
