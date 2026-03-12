class Workorder < ApplicationRecord
  include TenantUtils
  include Storext.model

  store :data, coder: JSON

  has_paper_trail
  belongs_to :customer, optional: true

  belongs_to :company, optional: true
  belongs_to :order, optional: true
  belongs_to :bom, optional: true
  belongs_to :product
  belongs_to :user, optional: true
  belongs_to :machine, optional: true
  belongs_to :demand_line_item, optional: true
  belongs_to :parent, class_name: 'Workorder', primary_key: :uuid, foreign_key: :parent_uuid, optional: true, inverse_of: :children
  has_many :children, class_name: 'Workorder', primary_key: :uuid, foreign_key: :parent_uuid, dependent: :nullify, inverse_of: :parent
  has_many :productions, dependent: :nullify
  has_many :downtimes_workorders, dependent: :destroy
  has_many :allocated_products, dependent: :destroy
  has_many :quality_checks, dependent: :destroy, as: :checkable, inverse_of: :checkable
  has_many :iterations, dependent: :destroy
  has_many :sub_productions, dependent: :destroy
  has_many :origin_documents, as: :origin_document, class_name: 'StockPicking', dependent: :destroy, inverse_of: :origin_document
  has_many :stock_pickings, as: :origin_document, dependent: :destroy, inverse_of: :origin_document
  has_many :origin_documents, as: :documentable, dependent: :destroy, inverse_of: :documentable

  validates :quantity, presence: true
  validates :quantity, numericality: { greater_than: 0.0 }

  scope :internal, -> { where(internal: true) }
  scope :external, -> { where(internal: false) }
  scope :pending, -> { where(status: 'pending') }
  scope :in_production, -> { where(status: %w[production stopping]) }
  scope :assigned_to_machine, -> { includes(:order).where.not(machine_id: nil) }

  enum status: { 'pending' => 0, 'production' => 1, 'stopping' => 2, 'paused' => 3, 'completed' => 4 }

  before_save :assign_current_operation
  after_commit :on_create_integrations_callbacks, on: [:create]
  after_commit :create_iterations, on: %i[create]
  after_commit :update_bom_id, :update_aps_callbacks, :on_update_integrations_callbacks, :check_status, on: [:update]
  after_commit :update_duedate_workorder, on: %i[create]
  after_update_commit :update_remaining_quantity, :update_cost
  after_update_commit :update_order_step, if: -> { current_company.order_step_sync_based_on_workorder_status }
  after_update_commit :update_totals!

  def update_totals!
    return if order.blank?

    order_workorders = order.workorders.includes(:productions)

    order.demand_line_items.includes(:product).each do |line_item|
      product  = line_item.product
      quantity = line_item.quantity.to_f

      totals = order.compute_product_estimates(product, quantity, order_workorders, Set.new)

      line_item.update_columns(
        estimated_min: totals[:estimated_min],
        estimated_max: totals[:estimated_max],
        remaining_min: totals[:remaining_min],
        remaining_max: totals[:remaining_max]
      )

      Rails.logger.debug "===> Updating totals for Order ##{order.id}, LineItem ##{line_item.id}, totals: #{totals.inspect}"
    end

    order.update_totals_cache
  end

  def update_order_step
    return unless order

    if quantity_delivered_exceeds_order_quantity(order)
      order.update_column(:step, 3)
      return
    end
    workorders_statuses = order.workorders.pluck(:status).map { |v| Workorder.statuses[v] }
    if workorders_statuses.any? { |status| [1, 2, 3].include?(status) }
      order.update_column(:step, 1)
    elsif workorders_statuses.all?(0)
      order.update_column(:step, 0)
    elsif workorders_statuses.all?(4) && order.step != 4
      if quantity_delivered_exceeds_order_quantity(order)
        order.update_column(:step, 3)
      else
        order.update_column(:step, 2)
      end
    end
  end

  def current_company
    Company.find_by(subdomain: Apartment::Tenant.current)
  end

  after_update_commit do
    unless saved_change_to_attribute?(:machine_id)
      broadcast_update_to("#{current_company.subdomain}/workorder/#{id}/production_board", partial: 'manufacturing/workorders/workorder', target: "production_workorder-#{id}", locals: {
                            workorder: self,
                            current_company: current_company,
                            users: User.undeleted_user.with_any_role(:production, :production_admin),
                            machines: Machine.undeleted_machine.order(:sort).all,
                            last_remaining_quantity: attribute_before_last_save(:data)['remaining_quantity'],
                            last_produced_quantity: attribute_before_last_save(:produced_quantity)
                          })
      broadcast_update_to("#{current_company.subdomain}/workorder/#{id}", partial: 'manufacturing/machines/partials/workorder', target: "workorder-#{id}", locals: { workorder: self, last_produced_quantity: attribute_before_last_save(:produced_quantity), current_company: current_company })
    end
  end

  after_create :estimate_finish_datetime_creation_callback, :generate_color
  around_update :re_estimte_finish_datetimes

  store_attributes :data do
    color String, default: '3b5fff'
    planned_quantity Float, default: nil
    unit_price Float, default: nil
    current_operation_id Integer, default: nil
    produced_operations Hash, default: {}
    remaining_quantity Float, default: 0
    scale_id Integer, default: nil
    used_batches Hash, default: {}
  end

  def update_remaining_quantity
    update_column(:data, data.merge(remaining_quantity: remaining))
  end

  def current_iteration
    Iteration.find(current_iteration_id) if current_iteration_id
  end

  def self.mrp
    all.map do |wo|
      merged_hash = {}
      bom ||= wo.product&.default_bom
      wo.product&.all_required_qty_component_ids_recursion(bom, wo.remaining)&.flatten&.each do |hash|
        merged_hash.merge!(hash || {})
      end
      { wo => merged_hash }
    end
  end

  def self.global_mrp
    global = {}
    all.find_each do |wo|
      merged_hash = {}
      bom ||= wo.product&.default_bom
      wo.product&.all_required_qty_component_ids_recursion(bom, wo.remaining)&.flatten&.each do |hash|
        merged_hash.merge!(hash || {}) { |_key, oldval, newval| newval + oldval }
      end
      global.merge!(merged_hash) { |_key, oldval, newval| newval + oldval }
    end
    global
  end

  def current_operation
    workorder_operation = Operation.find_by(id: current_operation_id)
    product.operations.where.not(operation_type: 'quality_control').find(current_operation_id) if workorder_operation
  end

  def assign_current_operation
    return unless product.operations.where.not(operation_type: 'quality_control').any?

    product.operations&.where&.not(operation_type: 'quality_control')&.reverse&.each do |operation|
      next if produced_operations[operation.id.to_s] && produced_operations[operation.id.to_s] >= quantity

      if current_operation_id.blank?
        self.current_operation_id = operation.id
        return
      end
    end
  end

  def assign_to_next_machine
    return unless current_operation_id

    machines = current_operation.operations_machines&.map(&:machine)
    return unless machines.any?

    machines.each(&:re_estimte_workorders_finish_datetimes!)

    next_available_machine_id = machines&.each_with_object({}) do |machine, hash|
      hash[machine.id] = machine.available_at
    end&.sort_by { |_key, value| value }&.first&.first

    update(machine_id: next_available_machine_id)
  end

  def self.filtred_params(params)
    result = current_scope || self
    # result = result.joins(:product, :machine).where('products.name ILIKE :search OR machines.name ILIKE :search OR productions.number ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?

    return result if params.nil?

    result = result.includes(:product, :machine, :user, :order, order: :customer).where('products.name ILIKE :search OR machines.name ILIKE :search OR users.firstname ILIKE :search OR users.lastname ILIKE :search OR customers.name ILIKE :search OR CAST(orders.number AS VARCHAR) ILIKE :search  ', search: "%#{params[:search]}%").references(:product, :machine, :user, :order) if params[:search].present?
    result = result.joins(:order).where('orders.duedate >= ?', params[:since]) if params[:since].present?
    result = result.joins(:order).where('orders.duedate <= ?', params[:till]) if params[:till].present?

    result = result.where(user_id: params[:user_id]) if params[:user_id].present?

    result = result.where(machine_id: params[:machine_id]) if params[:machine_id].present?

    result = result.includes(:product).where(products: { name: params[:product_name] }) if params[:product_name].present?

    result = result.where(product_id: params[:product_id]) if params[:product_id].present?

    result = result.where(status: params[:status]) if params[:status].present?

    if params[:area_id].present?
      area = Area.find(params[:area_id])
      machine_ids = area.machine_ids
      product_ids = OperationsMachine.where(machine_id: machine_ids).map { |op_machine| op_machine.operation.product.id }
      result = result.where(machine_id: machine_ids).or(result.where(product_id: product_ids)).distinct
    end

    result
  end

  def consumed_articles_with_waste
    ConsumedArticle.includes(:product).where(production_id: production_ids).group('products.id', 'products.name', 'products.reference').sum(:quantity)
  end

  def odoo_workorder
    Integrations::Odoo::Models::ManufacturingOrder.find reference if reference
  end

  def workorder_bom
    bom || product.default_bom
  end

  def consumed_articles_without_waste
    ConsumedArticle.includes(:product).where(production_id: production_ids).group('products.id', 'products.name', 'products.reference').sum(:quantity).map do |k, v|
      waste_qty = Waste.where(production_id: production_ids, product_id: k[0]).sum(:quantity)
      diff = v - waste_qty
      diff = diff.negative? ? 0 : diff
      [k, diff]
    end
  end

  def generate_color
    color = parent&.color || choose_color(id)
    self.color = color
  end

  def choose_color(number)
    generator = ColorGenerator.new saturation: 0.73, lightness: 0.68

    (number % 16).times do
      generator.create_hex
    end

    generator.create_hex
  end

  def update_aps_callbacks
    set_planned_times
    reschedule_following_workorders
  end

  def on_update_integrations_callbacks
    Integration.on_update_callbacks(self)
  end

  def on_create_integrations_callbacks
    Integration.on_create_callbacks(self)
  end

  def reschedule_following_workorders
    return unless machine

    finsih_time = planned_finish_datetime
    wo = machine.workorders.where.not(id: id).where('planned_start_datetime < ? AND planned_finish_datetime > ?', planned_finish_datetime, planned_start_datetime).order(planned_start_datetime: :asc).first

    return unless wo

    duration = wo.planned_finish_datetime - wo.planned_start_datetime
    wo.update_columns(planned_start_datetime: planned_finish_datetime, planned_finish_datetime: finsih_time + duration)
    wo.reschedule_following_workorders
    machine.re_estimte_workorders_finish_datetimes!
  end

  def beautiful_name
    "#{product&.name} | #{order&.customized_number} "
  end

  def find_product_id
    return if product_id

    self.product_id = Product.find_by(uuid: product_uuid).id if product_uuid
    self.product_id = Product.find_by(reference: product_ref).id if product_ref
  end

  def set_planned_times
    default_duration = 8
    if machine
      return if planned_start_datetime && planned_finish_datetime

      wos = machine.workorders.where.not(planned_finish_datetime: nil).order(planned_finish_datetime: :asc)
      starting_time = if wos.any? && wos.last.planned_finish_datetime > Time.zone.now
                        machine.next_available_timeslot(default_duration)
                      else
                        Time.zone.now
                      end
      update(planned_start_datetime: starting_time, planned_finish_datetime: starting_time + default_duration.hours)
    else
      update_columns(planned_start_datetime: nil, planned_finish_datetime: nil)
    end
  end

  def self.delete_all_estimated_finish_datetime!
    update_all(estimated_finish_datetime: nil)
  end

  def user_name
    user&.firstname
  end

  def remaining
    rest = quantity - produced_quantity
    return 0 if rest.negative?

    rest
  end

  def planned_duration
    (planned_finish_datetime - planned_start_datetime) / 3600
  end

  def estimated_remaining_duration
    return 'N/A' unless machine && product.default_operation&.find_operation_machine(machine)

    product.default_operation&.find_operation_machine(machine)&.estimated_duration(remaining)
  end

  def to_pending!
    transaction do
      cached_machine = machine
      update_columns(machine_id: nil, updated_at: Time.zone.now)
      cached_machine.re_estimte_workorders_finish_datetimes!
      pending!
    end
  end

  def estimate_finish_datetime_creation_callback
    return unless machine

    estimate_finish_datetime!(machine.available_at)
  end

  def estimate_finish_datetime!(starting_time = nil)
    if product.default_operation
      product_operation_machine = product.default_operation.find_operation_machine(machine)
      unit_duration = product_operation_machine&.unit_duration
      return unless unit_duration

      duration = production? ? (unit_duration * remaining).hours : product_operation_machine.estimated_duration(remaining) * 3600
    else
      productions = Production.where(product: product, machine: machine).last(10)
      duration = productions.any? && !productions.sum(&:quantity).zero? ? ((productions.sum(&:duration) / productions.sum(&:quantity)) * remaining) * 3600 : 0
    end
    Time.use_zone(current_company.timezone) do
      starting_time ||= Time.zone.now
      @estimated_finish_time = starting_time + duration
    end
    update_column(:estimated_finish_datetime, @estimated_finish_time)
  end

  def re_estimte_finish_datetimes
    update_column(:estimated_finish_datetime, nil)

    cached_machine_id = machine_id_was || machine_id
    yield

    return unless cached_machine_id

    machine = Machine.find(cached_machine_id)
    return if machine.workorders&.last&.uuid == uuid

    machine.re_estimte_workorders_finish_datetimes!
  end

  def self.records_grouped_by_calander_week(_field = 'created_at')
    all.includes(:order).order('orders.duedate ASC, workorders.step ASC').each_with_object({}) do |workorder, hash|
      duedate = workorder&.duedate || workorder&.order&.duedate

      week_number = duedate.strftime('%U').to_i.zero? ? 52 : duedate.strftime('%U').to_i
      hash[week_number] = [] unless hash[week_number]
      hash[week_number] << workorder
    end
  end

  def duedate_week_number
    duedate.strftime('%U').to_i
  end

  def find_best_path
    product.default_operation&.best_path(remaining)
  end

  def complete?
    return true if produced_quantity >= quantity && machine.nil?

    false
  end

  def open?
    return true if produced_quantity < quantity

    false
  end

  def machine_name
    machine&.name
  end

  def quantity_rounded
    quantity.round(0)
  end

  def check_status
    if product.default_bom && product.default_bom.operations&.where&.not(operation_type: 'quality_control')&.count.to_f <= 1
      completed_produced_quantity = productions.active.sum(:quantity)
      update_column(:status, 4) if completed_produced_quantity >= quantity
      update_column(:produced_quantity, completed_produced_quantity) if completed_produced_quantity != produced_quantity
    else
      all_operations_completed = false
      product.default_bom&.operations&.where&.not(operation_type: 'quality_control')&.find_each do |operation|
        produced_quantity_per_operation = 0
        produced_quantity_per_operation = produced_operations[operation.id.to_s].to_f if produced_operations[operation.id.to_s]
        if produced_quantity_per_operation < quantity
          all_operations_completed = false
          break
        else
          all_operations_completed = true
        end
      end

      if all_operations_completed
        update_columns(status: 4, machine_id: nil)
        update_column(:produced_quantity, produced_operations[product.default_bom.operations.where.not(operation_type: 'quality_control').pluck(:id).first.to_s]) if produced_operations[product.default_bom.operations.where.not(operation_type: 'quality_control').pluck(:id).first.to_s] != produced_quantity
      end
    end
  end

  def update_bom_id
    bom = Bom.find_by(reference: bom_reference) if bom_reference.present?
    update_column(:bom_id, bom.id) if bom
  end

  def update_duedate_workorder
    return unless order

    update_column(:duedate, order.duedate)
  end

  def on_destroy_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists?

    Integration.on_destroy_callbacks(self)
  end

  def close_workorder_integrations_callbacks
    return true unless Make.active.exists?

    Make.on_close_workorder_update_callbacks(self)
  end

  def create_iterations
    return unless product.packagings.any? && current_company.workorder_iteration_feature && iterations.empty?

    packaging_quantity = product.packagings.first&.quantity.to_f

    return if packaging_quantity.zero?

    (quantity / packaging_quantity).floor.times do
      iterations.create(quantity: packaging_quantity)
    end
    iterations.create(quantity: quantity % packaging_quantity) unless (quantity % packaging_quantity).zero?
    update_column(:current_iteration_id, iterations.order(id: :asc).first.id)
  end

  def total_consumed_electricity
    productions.sum { |production| production.consumed_electricity_cost.to_f }
  end

  def total_labor_cost
    productions.includes(machine: { operator_allocations_machines: { operator_allocation: :operator } }).sum do |production|
      production.operator_allocations_cost.to_f
    end
  end

  def total_machine_cost
    productions.includes(:machine).sum { |p| p.calculate_machine_cost.to_f }
  end

  def total_consumed_articles_cost
    productions.sum { |p| p.consumed_articles.sum(&:cost).to_f }
  end

  def total_downtime_cost
    productions.sum { |production| production.downtimes.sum { |downtime| downtime.duration * downtime.machine&.share_per_hour.to_f } }
  end

  def update_cost
    update_column(:cost, productions.sum(:cost))
  end

  def close_workorder(new_quantity = nil)
    update_attributes = { status: 4, machine_id: nil, updated_at: Time.zone.now }
    update_attributes[:quantity] = new_quantity if new_quantity
    update_columns(update_attributes)
    close_workorder_integrations_callbacks
  end

  private

  def quantity_delivered_exceeds_order_quantity(order)
    quantity_delivered_map = Hash.new(0)
    order.delivery_notes.each do |delivery_note|
      delivery_note.transactions.each do |transaction|
        quantity_delivered_map[transaction.product_id] += transaction.quantity
      end
    end
    order.demand_line_items.group_by(&:product_id).each do |product_id, items|
      ordered_quantity = items.sum(&:quantity)
      delivered_quantity = quantity_delivered_map[product_id]
      return false if delivered_quantity < ordered_quantity
    end
    true
  end
end
