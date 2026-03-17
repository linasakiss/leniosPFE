class Transaction < ApplicationRecord
  include Storext.model
  attr_accessor :batch_ref

  scope :ordred, -> { order('date DESC NULLS LAST') }
  scope :inbound, -> { where(transaction_type: :in) }
  scope :outbound, -> { where(transaction_type: :out) }
  scope :productions, -> { where(transaction_type: :out, transactionable_type: 'Production') }

  store :meta_params, coder: JSON
  belongs_to :warehouse
  belongs_to :product
  belongs_to :user, optional: true # deprecated
  belongs_to :order, optional: true
  belongs_to :delivery_note, optional: true
  belongs_to :inventory, optional: true
  belongs_to :transactionable, polymorphic: true, optional: true
  belongs_to :batch, optional: true
  belongs_to :transactorable, polymorphic: true
  belongs_to :stock_picking, optional: true

  has_many :quality_checks, dependent: :destroy, as: :checkable, inverse_of: :checkable

  accepts_nested_attributes_for :batch

  enum transaction_type: { in: 0, out: 1 }

  after_commit :generate_batch_codes, :calculate_quantity, on: %i[create update]
  after_commit :calculate_goals_current_achievement, on: %i[create update destroy]
  after_commit :check_alert_existence, on: %i[create update]
  after_commit :update_counts, :on_create_integrations_callbacks, :create_workorder_allocated_products, on: %i[create]
  after_commit :on_update_integrations_callbacks, on: %i[update]
  after_save :schedule_quality_check_alert, if: :saved_change_to_next_quality_check_date?
  after_save :schedule_quality_check_reset, if: :saved_change_to_next_quality_check_date?

  before_update :update_counts_on_update

  before_destroy :reset_counts, :on_destroy_integrations_callbacks

  validates :quantity, numericality: { other_than: 0.0 }
  validates :quantity, presence: true
  validates :transaction_type, presence: true, inclusion: { in: %w[in out] }
  validate :system_lock_stock_postive_quantity
  validate :system_lock_stock_orders_reservation

  has_paper_trail

  validate :batch_product_matches_transaction

  store_attributes :meta_params do
    batch_sync_link Boolean, default: false
  end

  def current_company
    @current_company ||= Company.find_by(subdomain: Apartment::Tenant.current)
  end

  def on_update_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists? || Swiver.active.exists?

    if Swiver.active.exists?
      swiver = Swiver.active.first
      return unless swiver.finished_product_warehouse_id.present? && warehouse_id == swiver.finished_product_warehouse_id
    end

    Integration.on_update_callbacks(self)
  end

  def on_create_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists? || Swiver.active.exists?

    if Swiver.active.exists?
      swiver = Swiver.active.first
      return unless swiver.finished_product_warehouse_id.present? && warehouse_id == swiver.finished_product_warehouse_id
    end

    Integration.on_create_callbacks(self)
  end

  def generate_batch_codes
    return unless batch

    batch.save_qr_details_and_generate_codes
  end

  def calculate_goals_current_achievement
    dayly_goals = Goal.where(goal_timeframe: :daily).where(day: date&.day, month: date&.month, year: date&.year)
    weekly_goals = Goal.where(goal_timeframe: :weekly).where(week: date&.strftime('%-V'), year: date&.year)
    monthly_goals = Goal.where(goal_timeframe: :monthly).where(month: date&.month, year: date&.year)
    yearly_goals = Goal.where(goal_timeframe: :yearly).where(year: date&.year)

    dayly_goals.each(&:calculate_current_achievement)
    weekly_goals.each(&:calculate_current_achievement)
    monthly_goals.each(&:calculate_current_achievement)
    yearly_goals.each(&:calculate_current_achievement)
  end

  def check_alert_existence
    warehouse_product = WarehousesProduct.find_by(warehouse_id: warehouse.id, product_id: product.id)
    warehouse_product_quantity = warehouse_product&.quantity.to_f
    if transaction_type == 'out' && !batch_id.nil? && !batch.expiration_date.nil? && batch.quantity <= 0
      dlc_batches = warehouse.transactions.where(product_id: product.id).joins(:batch).where('batches.quantity > 0 AND batches.expiration_date <= ?', Time.zone.now + product.lead_time.months).distinct('batches.id')
      if dlc_batches.empty?
        warehouse_product.update_column(:dlc_alert_exists, false)
      end
    end
    if warehouse_product_quantity > product.stock_min && (product.stock_max.zero? || warehouse_product_quantity < product.stock_max)
      warehouse_product.update_columns(stock_max_alert_exists: false, stock_min_alert_exists: false)
    else
      max_alert_changed = product.stock_max <= warehouse_product_quantity unless product.stock_max.nil? || product.stock_max.zero? # the alert should be checked only if the user configure a max Threshold
      min_alert_changed = product.stock_min >= warehouse_product_quantity unless product.stock_min.nil? || product.stock_min.zero? # the alert should be checked only if the user configure a min Threshold
      User.undeleted_user.all.find_each do |user|
        if (user.has_role?(:stock_admin) || user.has_role?(:administrator)) && !user.has_role?(:read_only)
          if batch&.expiration_date.present? && product.lead_time.present? && batch.quantity.positive?
            alert_date = batch&.expiration_date&. - product.lead_time.month
            Delayed::Job.enqueue(DlcStockJob.new(warehouse_product.id, warehouse_product.product_id, batch.id, user.id), run_at: alert_date)
          end
          if warehouse_product.stock_max_alert_exists != max_alert_changed && product.stock_max.present? && product.stock_max != 0
            type = 'max'
            Delayed::Job.enqueue(StockQuantityJob.new(warehouse_product.id, user.id, max_alert_changed, type, current_company.subdomain, warehouse))
          elsif warehouse_product.stock_min_alert_exists != min_alert_changed && product.stock_min.present? && product.stock_min != 0
            type = 'min'
            Delayed::Job.enqueue(StockQuantityJob.new(warehouse_product.id, user.id, min_alert_changed, type, current_company.subdomain, warehouse))
          end
        end
      end
    end
    return unless warehouse_product_quantity <= 0

    warehouse_product.update_columns(stock_max_alert_exists: false, stock_min_alert_exists: false, dlc_alert_exists: false)
  end

  def system_lock_stock_postive_quantity
    return true unless current_company.system_lock_stock_postive_quantity

    warehouse_product = WarehousesProduct.find_by(warehouse: warehouse, product: product)
    current_quantity = batch&.unallocated_quantity || warehouse_product&.quantity || 0
    new_quantity = current_quantity + quantity if transaction_type == 'in'
    new_quantity = current_quantity - quantity if transaction_type == 'out'
    if new_quantity.negative?
      errors.add(:quantity, I18n.t('activerecord.errors.models.transaction.attributes.quantity.stock_quantity_negative', quantity_available: current_quantity))
      return false
    end
    true
  end

  def system_lock_stock_postive_quantity_for_destroy
    return unless current_company.system_lock_stock_postive_quantity

    warehouse_product = WarehousesProduct.find_by(warehouse: warehouse, product: product)
    current_quantity = batch&.unallocated_quantity || warehouse_product&.quantity || 0
    new_quantity = current_quantity - quantity if transaction_type == 'in'
    new_quantity = current_quantity + quantity if transaction_type == 'out'
    return unless new_quantity.negative?

    errors.add(:quantity, I18n.t('activerecord.errors.models.transaction.attributes.quantity.stock_quantity_negative', quantity_available: current_quantity))
    throw(:abort)
  end

  def system_lock_stock_orders_reservation
    return true unless new_record?
    return true unless current_company.system_lock_stock_orders_reservation
    return true unless order

    inbound_quantity = order.transactions.where(product: product, warehouse: warehouse, transaction_type: :in).sum(:quantity)
    outbound_quantity = order.transactions.where(product: product, warehouse: warehouse, transaction_type: :out).sum(:quantity)
    current_quantity = inbound_quantity - outbound_quantity
    new_quantity = current_quantity + quantity if transaction_type == 'in'
    new_quantity = current_quantity - quantity if transaction_type == 'out'
    if new_quantity.negative?
      errors.add(:quantity, I18n.t('activerecord.errors.models.transaction.attributes.quantity.stock_order_quantity_negative', quantity_available: current_quantity, order_name: order.customized_number))
      return false
    end
    true
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self
    if params[:search].present?
      result = result.left_joins(:warehouse, :product, :user).where('products.name ILIKE :search OR users.firstname ILIKE :search OR warehouses.name ILIKE :search OR transactions.note ILIKE :search', search: "%#{params[:search].strip}%")
    end

    result = result.includes(:warehouse, :product, :user)

    result = result.where('transactions.date >= ?', params[:since]) if params[:since]

    result = result.where('transactions.date <= ?', params[:till]) if params[:till]

    result = result.where(transaction_type: params[:transaction_type]) if params[:transaction_type]
    result = result.where(warehouse_id: params[:warehouse_id]) if params[:warehouse_id]

    result = result.includes(:product).where(products: { name: params[:product_name] }) if params[:product_name]
    result
  end

  def update_counts_on_update
    transaction do
      reset_quantities
      update_warehouse_product_relation
      reset_remaining_quantity
      update_product_count
      update_batch_quantity if batch
    end
  end

  def reset_remaining_quantity
    old_transactions = Transaction.where(product_id: product_id, warehouse_id: warehouse_id).where('transactions.date >= ?', date)
    old_value = quantity_was
    new_value = quantity
    if old_transactions.count > 1
      case transaction_type
      when 'in'
        diff = new_value - old_value
      when 'out'
        diff = old_value - new_value
      end
      old_transactions.ordred.each do |t|
        t.update_column(:remaining_quantity, t.remaining_quantity + diff)
      end
    else
      update_column(:remaining_quantity, WarehousesProduct.find_by(product_id: product_id, warehouse_id: warehouse_id).quantity)
    end
  end

  def name
    "#{batch&.number} - #{batch&.supplier&.name} - #{transaction_type.upcase} - #{quantity} - #{created_at.strftime('%d-%m-%Y %H:%M')}"
  end

  def update_counts
    transaction do
      update_warehouse_product_relation
      update_column(:remaining_quantity, WarehousesProduct.find_by(product_id: product_id, warehouse_id: warehouse_id).quantity)
      update_product_count
      update_batch_quantity if batch
    end
  end

  def update_batch_quantity
    batch_quantity = if batch.image_stock_source?
                       batch.transactions.where(transaction_type: :in).sum(:quantity)
                     else
                       batch.transactions.where(transaction_type: :in).sum(:quantity) - batch.transactions.where(transaction_type: :out).sum(:quantity)
                     end
    batch.update_column(:quantity, batch_quantity)
  end

  def reset_quantities
    warehouse_product = WarehousesProduct.find_or_create_by(warehouse_id: warehouse_id, product_id: product_id_was)
    case transaction_type
    when 'in'
      product.quantity -= quantity_was
      warehouse_product.quantity -= quantity_was
      product.save
      warehouse_product.save
    when 'out'
      product.quantity += quantity_was
      warehouse_product.quantity += quantity_was
      product.save
      warehouse_product.save
    end
  end

  def update_product_count
    product.reset_and_calculate_global_stock
    product.save!
  end

  def update_warehouse_product_relation
    warehouse_product = WarehousesProduct.find_or_create_by(warehouse: warehouse, product: product)
    update_warehouse_product_quantity(warehouse_product)
  end

  def update_warehouse_product_quantity(warehouse_product)
    warehouse_product.quantity += quantity if transaction_type == 'in'
    warehouse_product.quantity -= quantity if transaction_type == 'out'
    warehouse_product.save
  end

  def update_remaining_quantity(warehouse_product)
    update_column(:remaining_quantity, warehouse_product.quantity)
  end

  def reset_counts
    system_lock_stock_postive_quantity_for_destroy
    transaction do
      reset_product_count
      reset_warehouse_product_relation
      reset_batch_count if batch
    end
  end

  def reset_batch_count
    if batch.transactions.count > 1
      case transaction_type
      when 'in'
        batch.quantity -= quantity
      when 'out'
        batch.quantity += quantity
      end
      batch.save
    else
      batch.destroy
    end
  end

  def reset_product_count
    case transaction_type
    when 'in'
      product.quantity -= quantity
    when 'out'
      product.quantity += quantity
    end
    product.save
  end

  def reset_warehouse_product_relation
    warehouse_product = WarehousesProduct.find_or_create_by(warehouse: warehouse, product: product)
    warehouse_product.quantity -= quantity if transaction_type == 'in'
    warehouse_product.quantity += quantity if transaction_type == 'out'
    warehouse_product.save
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

  def on_destroy_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists?

    Integration.on_destroy_callbacks(self)
  end

  def calculate_quantity
    quantity_formula = Formula.find_by(formula_type: 'Transaction_Quantity')&.formula
    new_quantity = quantity_formula.present? ? instance_eval(quantity_formula) : quantity
    update_column(:quantity, new_quantity) if new_quantity
  end

  def product_created_at
    product&.created_at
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

  def schedule_quality_check_alert
    return if next_quality_check_date.blank? || product.alert_duration.blank?

    alert_date = next_quality_check_date - product.alert_duration.days
    User.undeleted_user.find_each do |user|
      next unless (user.has_role?(:stock_admin) || user.has_role?(:administrator)) && !user.has_role?(:read_only)

      Delayed::Job.enqueue(
        QualityCheckAlertJob.new(id, user.id, product.id, warehouse.id, current_company.subdomain),
        run_at: alert_date.beginning_of_day
      )
    end
  end

  def schedule_quality_check_reset
    Delayed::Job.where('handler LIKE ?', "%ResetQualityCheckJob%transaction_id: #{id}%")
                .where(locked_at: nil, failed_at: nil, tenant: Apartment::Tenant.current)
                .delete_all

    return if next_quality_check_date.blank?

    Delayed::Job.enqueue(
      ResetQualityCheckJob.new(id),
      queue: 'SCHEDULED_QC',
      run_at: next_quality_check_date
    )
  end

  def visual_quantity
    return quantity unless transaction_type == 'in'

    in_txs = Transaction.where(batch_id: batch_id, warehouse_id: warehouse_id, transaction_type: 'in').order(:created_at)
    total_in = 0
    in_txs.each do |tx|
      total_in += tx.quantity
      out_qty = tx.batch.transactions.where(transaction_type: 'out', warehouse_id: warehouse_id).sum(&:quantity)
      return (total_in - out_qty).clamp(0, Float::INFINITY) if tx.id == id
    end
  end

  def create_workorder_allocated_products
    return unless stock_picking&.origin_document_type == 'Workorder'

    stock_picking.origin_document.allocated_products.create!(product: product, batch: batch, association_id: stock_picking.origin_document.product.default_bom.associations.find_by(component: product).id, quantity: quantity)
  end

  def self.filter_by_batch(transactions)
    grouped = transactions.group_by(&:batch_id)

    filtered_batches = grouped.select do |_batch_id, batch_transactions|
      batch = batch_transactions.first.batch
      next false unless batch

      inbound_transactions = batch.transactions.select do |t|
        t.transaction_type == 'in' && t.warehouse_id == batch_transactions.first.warehouse_id
      end
      next false if inbound_transactions.empty?

      visual_quantities = inbound_transactions.map(&:visual_quantity)

      if inbound_transactions.count == 1
        visual_quantities.first.positive?
      else
        visual_quantities.any?(&:positive?)
      end
    end

    filtered_batches.values.flatten
  end

  private

  def batch_product_matches_transaction
    return if batch.nil?

    return unless batch.product != product

    errors.add(:batch, I18n.t('errors.messages.invalid_batch_for_product'))
  end
end
