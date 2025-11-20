class DeliveryNote < ApplicationRecord
  include WithUUID

  belongs_to :company, optional: true
  belongs_to :warehouse
  belongs_to :order, optional: true
  has_one :customer, through: :order
  belongs_to :batch, optional: true
  has_many :transactions, as: :transactionable
  has_many :origin_documents, as: :origin_document, class_name: 'StockPicking', dependent: :destroy, inverse_of: :origin_document
  has_many :stock_pickings, as: :origin_document, dependent: :destroy, inverse_of: :origin_document
  has_many :origin_documents, as: :documentable, dependent: :destroy, inverse_of: :documentable
  accepts_nested_attributes_for :transactions

  validates :number, uniqueness: true

  after_commit :callback_update_order_step, on: %i[create update]
  after_commit :check_date, on: :create
  after_commit :assign_number, on: :create

  after_commit :on_create_integrations_callbacks, on: %i[create]
  after_commit :on_update_integrations_callbacks, on: [:update]

  def current_company
    Company.find_by(subdomain: Apartment::Tenant.current)
  end

  def assign_number
    self.number = self.class.find_number if number.blank?
  end

  def beautiful_number
    number.to_s.rjust(4, '0')
  end

  def check_date
    update(duedate: Time.zone.now) if duedate.nil?
  end

  def duedate
    super&.strftime('%d %b, %Y')
  end

  def self.find_number
    DeliveryNote.maximum(:number).to_i + 1
  end

  def callback_update_order_step
    return unless order
    return unless current_company.order_step_sync_based_on_workorder_status

    order.workorders.first&.update_order_step
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.joins(:order).joins(:warehouse)
                     .where('CAST (delivery_notes.number AS VARCHAR) ILIKE :search OR CAST (orders.number AS VARCHAR) ILIKE :search OR warehouses.name ILIKE :search OR delivery_notes.note ILIKE :search', search: "%#{params[:search].strip}%")
    end

    result
  end

  def on_create_integrations_callbacks
    return unless Swiver.active.exists?

    Integration.on_create_callbacks(self)
  end

  def on_update_integrations_callbacks
    return unless Swiver.active.exists?

    Integration.on_update_callbacks(self)
  end
end
