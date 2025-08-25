class Customer < ApplicationRecord
  include WithUUID

  belongs_to :company, optional: true
  has_many :orders, dependent: :nullify
  has_one :portal, foreign_key: :supplier_customer_id, primary_key: :uuid, inverse_of: :supplier_customer, dependent: :destroy
  validates :name, presence: true
  validates :reference, uniqueness: { allow_blank: true }
  validates :foreign_id, uniqueness: { allow_nil: true }

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ilike :search OR contact_name ilike :search OR email ilike :search OR reference ilike :search', search: "%#{params[:search].strip}%")
    end

    result
  end

  def self.smart_find(identifier)
    case identifier.to_s.downcase
    when /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/
      find_by(uuid: identifier.to_s.downcase)
    when /^\d+/
      find_by(id: identifier)
    else
      find_by(reference: identifier.to_s)
    end
  end
end
