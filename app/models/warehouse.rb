class Warehouse < ApplicationRecord
  include WithUUID

  has_many :transactions, dependent: :destroy
  has_many :delivery_notes, dependent: :destroy
  has_many :warehouses_products, dependent: :destroy
  has_many :inventories, dependent: :destroy
  has_many :products, through: :warehouses_products, dependent: :nullify
  has_many :automation_products, class_name: 'Product', foreign_key: :default_warehouse_id, dependent: :nullify

  validates :name, presence: true

  default_scope { where(deleted: false) }
  scope :deleted_warehouse, -> { where(deleted: true) }
  attribute :available_batch_quantity, default: 0.0

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ILIKE :search OR description ILIKE :search', search: "%#{params[:search].strip}%")
    end

    result
  end

  def soft_delete
    update(deleted: true)
    update(name: "#{name} (warehouse_deleted) ")
  end
end
