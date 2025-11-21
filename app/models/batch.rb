class Batch < ApplicationRecord
  include BatchBarcodeHelper

  validates :number, uniqueness: true
  validates :number, presence: true
  validates :reference, uniqueness: true, unless: -> { reference.blank? }

  has_many :transactions, dependent: :nullify
  has_many :allocated_products, dependent: :destroy
  has_many :productions, dependent: :nullify

  has_paper_trail

  belongs_to :product
  belongs_to :printer, optional: true
  belongs_to :supplier, optional: true
  belongs_to :batch_group, optional: true

  scope :available, -> { includes(:product, :supplier).where('batches.quantity > ?', 0).where(quality_check_validated: [true, nil]).order(id: :desc) }
  scope :unavailable, -> { includes(:product, :supplier).where('batches.quantity <= ?', 0).order(id: :desc) }
  scope :rejected, -> { includes(:product, :supplier).where('batches.quantity > ?', 0).where(quality_check_validated: false).order(id: :desc) }
  store :details, coder: JSON

  has_one_attached :qr_code
  has_one_attached :barcode
  after_commit :save_qr_details_and_generate_codes, :assign_unit_price, on: :create
  after_update :handle_expiration_date_update, if: :saved_change_to_expiration_date?
  after_save :schedule_quality_check_alert, if: :saved_change_to_next_quality_check_date?
  after_save :schedule_quality_check_reset, if: :saved_change_to_next_quality_check_date?

  def save_qr_details_and_generate_codes
    details = {}
    details['product_name'] = product.name
    details['product_id'] = product.id
    details['product_code'] = product.code if product.code
    details['lot'] = number
    details['qty'] = quantity
    details['supplier'] = supplier.name if supplier
    details['expiration_date'] = expiration_date.strftime('%Y%m%d') if expiration_date
    details['production_date'] = production_date.strftime('%Y%m%d') if production_date
    update_column(:details, details)
    generate_qr_code_and_bar_code
  end

  def translated_production_date
    return unless production_date

    I18n.l(production_date, format: :short)
  end

  def assign_unit_price
    return unless product.is_component?

    new_price = if supplier
                  product.prices.where(price_type: 0, supplier: supplier).max_by(&:created_at)
                else
                  product.prices.where(price_type: 0, supplier: nil).max_by(&:created_at)
                end

    return unless new_price

    update_columns(unit_price: new_price.amount, currency: new_price.currency)
  end

  def details_to_print
    batch_details = {}
    batch_details['product_name'] = product.name
    batch_details['product_id'] = product.id
    batch_details['lot'] = number
    batch_details['qty'] = quantity
    batch_details['production_date'] = production_date.strftime('%Y%m%d') if production_date
    batch_details
  end

  def generate_qr_code_and_bar_code
    GenerateQr.new(self, Apartment::Tenant.current).call
    update_column(:code, gs1_ean_128_code)
    GenerateBarcodeBatch.new(self, Apartment::Tenant.current).call
  end

  def beautifull_quantity
    "#{quantity} #{product.unit}"
  end

  def self.filtred_params(params)
    result = all.joins(:product)
    result = result.where(product_id: params[:product_id]) if params[:product_id].present?
    result = result.where(products: { is_component: true }) if params[:component].present?
    result = result.where(products: { is_final_product: true }) if params[:final].present?
    result = result.where(products: { is_semi_finished: true }) if params[:semi_finished].present?

    if params[:search].present?
      search_term = "%#{params[:search].strip}%"
      result = result.joins(:product)
                     .where('products.name ILIKE :search OR batches.number ILIKE :search OR CAST(batches.quantity AS TEXT) ILIKE :search', search: search_term)
    end

    result
  end

  def unallocated_quantity
    if image_stock_source
      allocated = respond_to?(:allocated_sum) ? allocated_sum : allocated_products.where('created_at > ?', image_stock_time).sum(:quantity)
      quantity.to_f - allocated.to_f
    else
      quantity.to_f - locked_quantity.to_f
    end
  end

  def number_from_id
    (id || self.class.last&.id&.next || 1).to_s.rjust(7, '0')
  end

  def number_from_batch_group
    if batch_group
      "#{batch_group&.number}-#{(batch_group.batches&.count&.next || 1).to_s.rjust(7, '0')}"
    else
      number_from_id
    end
  end

  def self.number_from_id
    (last&.id&.next || 1).to_s.rjust(7, '0')
  end

  def name
    inbound_tx = transactions.select { |t| t.transaction_type == 'in' }.max_by(&:date)
    warehouse_name = inbound_tx&.warehouse&.name
    "#{number} - #{warehouse_name} - #{product.name} - #{supplier&.name} - A.Q: #{unallocated_quantity} - #{humane_date}"
  end

  def humane_date
    I18n.l(transactions.first.date, format: :short) if transactions.first&.date
  end

  def available_on_warehouses
    warehouses = []
    Warehouse.undeleted_warehouse.find_each do |warehouse|
      quantity_in = warehouse.transactions.inbound.where(batch: self).sum(:quantity)
      quantity_out = warehouse.transactions.outbound.where(batch: self).sum(:quantity)
      warehouse.available_batch_quantity = quantity_in - quantity_out
      warehouses << warehouse if warehouse.available_batch_quantity.positive?
    end
    warehouses.sort_by(&:available_batch_quantity).reverse
  end

  def handle_expiration_date_update
    product.handle_lead_time_update
  end

  def last_warehouse
    transactions.last&.warehouse
  end

  def recheck_alert?
    return false if next_quality_check_date.blank? || product.alert_duration.blank?

    start_date = next_quality_check_date - product.alert_duration.days

    if quality_check_validated.nil?
      Time.current >= start_date
    else
      Time.current >= start_date && Time.current < next_quality_check_date
    end
  end

  def current_company
    @current_company ||= Company.find_by(subdomain: Apartment::Tenant.current)
  end

  def schedule_quality_check_alert
    return if next_quality_check_date.blank? || product.alert_duration.blank?

    alert_date = next_quality_check_date - product.alert_duration.days
    warehouse = last_warehouse

    return if warehouse.blank?

    User.undeleted_user.find_each do |user|
      if (user.has_role?(:stock_admin) || user.has_role?(:administrator)) && !user.has_role?(:read_only)
        Delayed::Job.enqueue(
          QualityCheckAlertJob.new(id, user.id, product.id, warehouse.id, current_company.subdomain),
          run_at: alert_date.beginning_of_day
        )
      end
    end
  end

  def schedule_quality_check_reset
    Delayed::Job.where('handler LIKE ?', "%ResetQualityCheckJob%batch_id: #{id}%").where(locked_at: nil, failed_at: nil, tenant: Apartment::Tenant.current).delete_all

    return if next_quality_check_date.blank?

    Delayed::Job.enqueue(ResetQualityCheckJob.new(id),
                         queue: 'SCHEDULED_QC',
                         run_at: next_quality_check_date)
  end
end
