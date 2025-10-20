class Printer < ApplicationRecord
  store :printing_attributes, coder: JSON
  include Storext.model

  store_attributes :printing_attributes do
    width Integer, default: 0
    height Integer, default: 0
    barcode Boolean, default: false
    qr_code Boolean, default: false
    product_name String, default: ''
    product_reference String, default: ''
    product_code String, default: ''
    expiration_date String, default: ''
    production_date String, default: ''
    lot String, default: ''
    lot_quantity String, default: ''
    supplier String, default: ''
    rotate Boolean, default: false
    font_size Integer, default: 10
  end

  belongs_to :printed_by, polymorphic: true, optional: true

  has_many :warehouses, dependent: :nullify
  has_many :machines, dependent: :nullify

  validates :name, presence: true
  validates :url, presence: true, if: -> { api? }

  enum printer_type: { local: 0, api: 1 }

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self
    if params[:search].present?
      result = result.where('name::text ilike :search', search: "%#{params[:search].strip}%")
    end
    result
  end
end
