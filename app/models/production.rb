require 'rqrcode'
class Production < ApplicationRecord
  include WithUUID
  include Storext.model
  store :ot_data, coder: JSON

  WEIGHT_UNITS = %w[kg KG Kg kG].freeze

  store_attributes :ot_data do
    variable_consumed_article_id Array, default: []
    good_parts_last_counter_value Integer, default: 0
    bad_parts_last_counter_value Integer, default: 0
    all_parts_last_counter_value Integer, default: 0
    good_parts_initial_value Integer, default: 0
    type String, default: ''
    notice String, default: ''
  end

  enum status: { complete: 0, open: 1, progress: 2 }
  scope :active, -> { where(status: %i[progress complete]) }

  belongs_to :product, optional: true
  belongs_to :operation, optional: true
  belongs_to :user, optional: true
  belongs_to :company, optional: true
  belongs_to :order, optional: true
  belongs_to :machine
  belongs_to :workorder, optional: true
  belongs_to :bom, optional: true
  belongs_to :batch, optional: true
  belongs_to :shift, optional: true
  belongs_to :packaging, optional: true

  before_destroy :remove_related_transactions # This should always come before has_many :warehouse_transactions

  has_many :warehouse_transactions, class_name: 'Transaction', as: :transactionable, dependent: :destroy
  has_many :wastes, dependent: :destroy
  has_many :consumed_articles, dependent: :destroy
  has_many :quality_checks, dependent: :destroy
  has_many :origin_documents, as: :origin_document, class_name: 'StockPicking', dependent: :destroy, inverse_of: :origin_document
  has_many :stock_pickings, as: :origin_document, dependent: :destroy, inverse_of: :origin_document
  has_many :origin_documents, as: :documentable, dependent: :destroy, inverse_of: :documentable
  has_many :sub_productions, dependent: :destroy
  has_many :category_consumed_articles, dependent: :destroy

  accepts_nested_attributes_for :wastes
  accepts_nested_attributes_for :consumed_articles
  accepts_nested_attributes_for :sub_productions

  has_paper_trail

  before_save :clean_up_production,
              :store_old_workorder_id,
              :quantity_from_total_weight

  validate :quantity_validation
  validate :duration_validation

  validates :number, uniqueness: true
  validates :user, presence: true, if: -> { complete? }
  validates :product, presence: true, if: -> { validate_product_presence? }
  validates_associated :wastes
  validates_associated :consumed_articles
  validate :forumla_validation

  scope :recent, -> { where('date >= ?', Time.zone.today.beginning_of_day) }

  # Important! To not remove or edit this scope, it is used to join productions with operations and products(we can't use direct association because the production can be created with product or operation)
  scope :join_product, -> { left_outer_joins(:operation).joins('JOIN products ON products.id = COALESCE(productions.product_id, operations.product_id)') }

  after_create :check_date, :assign_number, :enqueue_company_automation_execution, :assign_current_note

  after_save :assign_workorder,
             :calculate_quantity,
             :calculate_workorder_produced_quantity,
             :update_old_workorder_produced_quantity,
             :calculate_weight,
             :caluclate_defective_quantity,
             :enqueue_consumption_calculations,
             :change_wo_estimated_finish_datetime,
             :calculate_quality_and_performance_and_global_waste

  after_commit :recalculate_workorder_totals, on: %i[create update destroy]

  after_update :check_product_changed?, :run_important_update_callbacks, :update_total_cost

  after_commit :enqueue_goals_calculations, :enqueue_labor_time_calculation, :assign_quality_defects, :assign_shift, on: %i[create update]

  before_destroy :update_workorder_produced_quantity_callback, :on_destroy_integrations_callbacks

  def recalculate_workorder_totals
    workorder&.update_totals!
  end

  def current_company
    current_company ||= Company.find_by(subdomain: Apartment::Tenant.current)
  end

  after_update_commit do
    broadcast_update_to("#{current_company.subdomain}/productions/#{id}", partial: 'manufacturing/machines/partials/production_details', target: "prod-#{id}", locals: {
                          last_production: self,
                          last_produced_quantity: attribute_before_last_save(:quantity),
                          last_defective_quantity: attribute_before_last_save(:defective_quantity),
                          current_company: current_company
                        })
  end

  attr_accessor :old_workorder_id, :old_operation_id, :old_product_id, :old_quantity

  def store_old_workorder_id
    self.old_workorder_id = workorder_id_was
    self.old_operation_id = operation_id_was
    self.old_product_id = product_id_was
    self.old_quantity = quantity_was
  end

  def safe_product
    product || operation&.product
  end

  def quantity_validation
    return true if Formula.find_by(formula_type: 'Quantity').present?
    return true if quantity.present?
    return unless machine.area&.reports_production_quantity

    errors.add(:quantity, :invalid_quantity)
  end

  def quantity_from_total_weight
    return if total_weight.blank? || machine.area&.reports_production_quantity
    return if quantity.present?

    self.quantity = total_weight
  end

  def orders
    # internal order hasn't demand line item to make sure that is work with all order types(internal & external) this query should be based on workorders not demand_line_items or with demand_line_items we need to make sure that internal order has demand_line_items(they hasn't now)
    orders = Order.includes(:workorders, :customer).where(workorders: { product_id: product_id }).where.not(step: 4)
    orders.any? ? orders.distinct : Order.where.not(step: 4)
  end

  def duration_validation
    return true if CustomProperty.where(field_type: 'datetime').any?
    return true if duration.present? && duration > 0

    errors.add(:duration, :invalid_duration)
  end

  def update_workorder_produced_quantity_callback
    update_workorder_produced_quantity(workorder_id, operation_id, product_id, quantity)
  end

  def update_old_workorder_produced_quantity
    update_workorder_produced_quantity(old_workorder_id, old_operation_id, old_product_id, old_quantity) if workorder_id != old_workorder_id && old_workorder_id.present?
  end

  def update_workorder_produced_quantity(wo_id, op_id, pr_id, qty)
    workorder = Workorder.find_by(id: wo_id)
    return unless workorder

    if pr_id.present?
      new_produced_quantity = workorder.produced_quantity - qty
      workorder.update(produced_quantity: new_produced_quantity)
      workorder.update(status: 4, machine_id: nil) if new_produced_quantity >= workorder.quantity
      workorder.update(machine_id: machine_id, status: 0) if workorder.status == 'completed' && new_produced_quantity < workorder.quantity
    else
      op_new_quantity = workorder.produced_operations[op_id].to_f - qty
      op_new_quantity = 0 if op_new_quantity.negative?
      workorder.update(produced_operations: workorder.produced_operations.merge({ op_id => op_new_quantity }))
    end
  end

  def downtimes
    company = current_company
    Downtime.includes(:workorders).where(user_id: user_id, machine_id: machine_id, shift_id: shift_id, workorders: { id: workorder_id }).where('end_datetime >= ? AND end_datetime <= ?', date.beginning_of_day + company.working_day_hours_shifting.hours, date.end_of_day + company.working_day_hours_shifting.hours).order(end_datetime: :desc)
  end

  def operator_allocations
    if machine&.operator_allocations_machines
      machine.operator_allocations_machines.map(&:operator_allocation).select { |oa| oa.from <= date && oa.to >= date }.uniq
    else
      OperatorAllocation.joins(:operator_allocations_machines).where(operator_allocations_machines: { machine_id: machine.id }).where('operator_allocations.from <= ? AND operator_allocations.to >= ?', date, date).distinct
    end
  end

  def assign_workorder_to_next_machine
    return unless workorder
    return if workorder.current_operation_id == operation_id

    workorder.assign_to_next_machine
  end

  def self.filtred_params(params)
    result = current_scope || self

    return result if params.nil?

    result = result.joins(:product, :machine).where('products.name ILIKE :search OR machines.name ILIKE :search OR productions.number ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?
    if params[:since] || params[:till]
      company = Company.find_by(subdomain: Apartment::Tenant.current)
      result = result.where('productions.date > ?', params[:since] + company.working_day_hours_shifting.hours) if params[:since]

      result = result.where('productions.date <= ?', params[:till] + 0.000000001.seconds + company.working_day_hours_shifting.hours) if params[:till]
    end

    result = result.where(number: params[:number]) if params[:number]

    result = result.where(user_id: params[:user_id]) if params[:user_id]

    result = result.where(machine_id: params[:machine_id]) if params[:machine_id]

    result = result.where(products: { name: params[:product_name] }) if params[:product_name]

    result = result.where(machine_name: { name: params[:machine_name] }) if params[:machine_name]

    result = result.where(product_id: params[:product_id]) if params[:product_id]

    result = result.where(workorder_id: params[:workorder_id]) if params[:workorder_id]

    result = result.where(status: params[:status]) if params[:status]

    result = result.where(shift_id: params[:shift_id]) if params[:shift_id]

    result
  end

  def name
    "#{operation&.product&.name || product&.name} - #{operation&.name}"
  end

  def details
    "#{number} || #{operation&.product&.name || product&.name} - #{operation&.name}"
  end

  def enqueue_labor_time_calculation
    return unless operator_allocations.any?

    operator_allocation_labor_times = operator_allocations.map do |operator_allocation|
      labor_time_of_an_operator_allocation(operator_allocation)
    end.compact
    update_column(:labor_time, operator_allocation_labor_times.sum)
  end

  # calculates the time spent on this production from the OperatorAllocation instance
  def labor_time_of_an_operator_allocation(operator_allocation)
    range1_start_time = operator_allocation.from
    range1_end_time = operator_allocation.to
    range2_start_time = started_at
    range2_end_time = finished_at

    # Find the latest start time and the earliest end time to get the intersection
    intersection_start_time = [range1_start_time, range2_start_time].max
    intersection_end_time = [range1_end_time, range2_end_time].min

    # Calculate the duration of the intersection in seconds
    intersection_duration_seconds = [0, intersection_end_time - intersection_start_time].max

    # Convert the duration to hours
    intersection_duration_seconds / 3600.0
  end

  def enqueue_consumption_calculations
    Delayed::Job.enqueue(Productions::ConsumptionsCalculationsJob.new(Apartment::Tenant.current, id, previously_new_record?))
  end

  def enqueue_company_automation_execution
    Delayed::Job.enqueue(Productions::CompanyAutomationJob.new(Apartment::Tenant.current, id))
  end

  def enqueue_goals_calculations
    Delayed::Job.enqueue(Productions::GoalsCalculationsJob.new(Apartment::Tenant.current, id))
  end

  def calculate_weight
    return unless saved_changes.include?(:unit_weight) || saved_changes.include?(:total_weight) || saved_changes.include?(:quantity)

    if saved_changes.key?('unit_weight')
      update_column(:total_weight, unit_weight.to_f * quantity / 1000)
      update_column(:user_weight, 'unit_weight')

    elsif saved_changes.key?('total_weight')
      update_column(:unit_weight, total_weight.to_f / quantity * 1000)
      update_column(:user_weight, 'total_weight')

    elsif user_weight.blank?
      calculate_unit_weight_or_total_weight
    end
  end

  def caluclate_defective_quantity
    if defective_weight.to_f > 0 && unit_weight
      update_column(:defective_quantity, (defective_weight.to_f / unit_weight * 1000).round(2))
    elsif defective_quantity.to_f > 0 && unit_weight.to_f > 0
      update_column(:defective_weight, (defective_quantity.to_f * unit_weight / 1000).round(2))
    end
  end

  def calculate_unit_weight_or_total_weight
    return if quantity.to_f <= 0

    if total_weight.present?
      update_column(:unit_weight, total_weight.to_f / quantity * 1000)
      update_column(:user_weight, 'total_weight')

    elsif unit_weight.present?
      update_column(:total_weight, unit_weight.to_f * quantity.to_f / 1000)
      update_column(:user_weight, 'unit_weight')
    elsif product&.weight.present?
      product_unit_weight = product&.weight
      update_column(:unit_weight, product_unit_weight * 1000)
      update_column(:total_weight, product_unit_weight * quantity.to_f)
      update_column(:user_weight, 'unit_weight')

    end
  end

  def global_waste_quantity
    global_waste.to_f / unit_weight * 1000 if global_waste.to_f > 0 && unit_weight.present?
  end

  def consumed_articles_without_waste
    consumed_articles.includes(:product).map do |consumed_article|
      warehouse_transactions.where(product: consumed_article.product).map { |transaction| [consumed_article.product&.reference, transaction.quantity, transaction.batch&.number, transaction.warehouse&.name] }
    end
  end

  def finished_at
    date
  end

  def started_at
    date - duration.hours
  end

  def validate_product_presence?
    sub_productions.blank? && complete? && operation_id.blank?
  end

  def clean_up_production
    # In order for the reports not to count multiple times for the same produced product, when we add production for operati we need to make sure that the production does not have a product_id if it is not the last operation (Step = 0)
    # Only production with Operation STEP = 0 should count as a produced product

    return unless operation

    self.product_id = nil unless operation.last?(scope: Operation.production_operations)
  end

  def assign_workorder
    return if workorder&.product_id == product_id && workorder&.order_id == order_id

    wo = order&.workorders&.where(product: product)&.first
    return if wo.blank?

    update_column(:workorder_id, wo.id)
  end

  def calculate_goals_current_achievement
    dayly_goals = Goal.where(goal_timeframe: :daily).where(day: date.day, month: date.month, year: date.year)
    weekly_goals = Goal.where(goal_timeframe: :weekly).where(week: date.strftime('%-V'), year: date.year)
    monthly_goals = Goal.where(goal_timeframe: :monthly).where(month: date.month, year: date.year)
    yearly_goals = Goal.where(goal_timeframe: :yearly).where(year: date.year)

    dayly_goals.each(&:calculate_current_achievement)
    weekly_goals.each(&:calculate_current_achievement)
    monthly_goals.each(&:calculate_current_achievement)
    yearly_goals.each(&:calculate_current_achievement)
  end

  def assign_number
    update_column(:number, number_from_id) if number.blank?
  end

  def batch_number
    number || number_from_id
  end

  def number_from_id
    last_number = number || self.class.last&.number
    if last_number
      new_number = last_number.gsub(/\D/, '').to_i + 1
      new_number.to_s.rjust(7, '0')
    else
      (id || self.class.last&.id&.next || 1).to_s.rjust(7, '0')
    end
  end

  def self.number_from_id
    last_number = last&.number
    if last_number
      new_number = last_number.gsub(/\D/, '').to_i + 1
      new_number.to_s.rjust(7, '0')
    else
      (last&.id&.next || 1).to_s.rjust(7, '0')
    end
  end

  def self.parse_duration_to_float(hh, mm)
    minutes_in_decimal = mm / 60.0
    (hh + minutes_in_decimal)
  end

  def human_readable_duration
    total_minutes = (duration * 60).round
    hours = total_minutes / 60
    minutes = total_minutes % 60
    "#{hours} h #{minutes} m"
  end

  def human_readable_labor_time
    hours = labor_time.floor
    minutes = ("0.#{labor_time.to_s.split(/[.,]/).last}"&.to_f * 60).round
    "#{hours} h #{minutes} m"
  end

  def check_date
    update_column(:date, Time.zone.now) if date.nil?
  end

  def assign_shift
    return unless Shift.any?

    update_column(:shift_id, Shift.which_shift?(date).id) unless Shift.which_shift?(date).nil?
  end

  def assign_current_note
    update_column(:ot_data, ot_data.merge(notice: current_company.production_notice))
  end

  def translated_date
    return unless date

    I18n.l(date, format: :short)
  end

  def change_wo_estimated_finish_datetime
    return unless workorder

    workorder.estimate_finish_datetime!
  end

  def calculate_workorder_produced_quantity
    return unless workorder

    if product_id
      total_produced_quantity = workorder.productions.where(product_id: product_id).sum(:quantity)
      if total_produced_quantity >= workorder.quantity
        workorder.update(machine: nil, status: 4, produced_quantity: total_produced_quantity, produced_operations: workorder.produced_operations.merge({ operation_id => total_produced_quantity }))
      else
        workorder.update(produced_quantity: total_produced_quantity, produced_operations: workorder.produced_operations.merge({ operation_id => total_produced_quantity }))
        workorder.update(machine_id: machine_id, status: 0) if workorder.status == 'completed'
      end
    else
      total_produced_quantity = workorder.productions.where(operation_id: operation_id).sum(:quantity)
      workorder.update(produced_operations: workorder.produced_operations.merge({ operation_id => total_produced_quantity }))
      assign_workorder_to_next_machine
    end
  end

  def calculate_and_save_consumed_articles
    return unless complete? || progress?

    # Check this, not sure if this logic will be valid for all customers
    total_non_conformity_consumed_quantity = 0
    total_global_waste_quantity = 0
    non_conformity_quantity = 0
    total_consumed_quantity_not_variable_consumption = 0
    associations = if bom.present?
                     bom.associations
                   elsif workorder&.bom&.present?
                     workorder.bom.associations
                   else
                     product.default_bom&.associations
                   end
    associations&.includes(:component)&.order(variable_consumption: :asc)&.each do |association|
      next unless product && association.operation.nil? || (association.operation_id.present? && operation_id == association.operation_id)

      scrap_quantity = wastes.find_by(product: association.component)&.scrap_quantity || 0
      consumed_articles.find_or_initialize_by(product: association.component).tap do |consumed_article|
        # When product non-conformity
        if association.non_conformity_consumable == true && (unit_weight.present? || total_weight.present?)
          if defective_weight.to_f > 0 && association.variable_consumption == false
            non_conformity_quantity = calculate_consumed_quantity(association, unit_weight, defective_weight.to_f)
          elsif defective_weight.to_f > 0 && association.variable_consumption == true
            non_conformity_quantity = defective_weight.to_f - total_non_conformity_consumed_quantity
          elsif defective_quantity.to_f > 0 && association.variable_consumption == false
            non_conformity_quantity = calculate_consumed_quantity(association, unit_weight, defective_quantity * unit_weight)
          elsif defective_quantity.to_f > 0 && association.variable_consumption == true
            non_conformity_weight = defective_quantity * unit_weight / 1000
            non_conformity_quantity = non_conformity_weight - total_non_conformity_consumed_quantity
          end

          waste = wastes.find_or_create_by(product: association.component, waste_type: :non_conformity)
          non_conformity_quantity = 0 if non_conformity_quantity.to_f.negative?
          total_non_conformity_consumed_quantity += non_conformity_quantity.to_f if association.variable_consumption == false
          waste&.update_column(:quantity, non_conformity_quantity)
          waste.on_update_integrations_callbacks
        end

        # When product/machine global waste
        if association.global_waste_consumable == true
          if association.variable_consumption == false && global_waste.to_f > 0 && (unit_weight.present? || total_weight.present?)
            global_waste_quantity = calculate_consumed_quantity(association, unit_weight, global_waste)
            total_global_waste_quantity += global_waste_quantity
          elsif association.variable_consumption == true
            global_waste_quantity = global_waste.to_f - total_global_waste_quantity
          elsif global_waste.to_f.zero?
            global_waste_quantity = 0
          end

          waste = wastes.find_or_create_by(product: association.component, waste_type: :global)
          waste&.update_column(:quantity, global_waste_quantity * association.bom_weight_proportion)
          waste.on_update_integrations_callbacks
        end

        # Common Material Waste
        common_waste_quantity = wastes.find_by(product: association.component, waste_type: :common)&.quantity || 0
        non_conformity_waste_quantity = wastes.find_by(product: association.component, waste_type: :non_conformity)&.quantity || 0
        global_waste_quantity = wastes.find_by(product: association.component, waste_type: :global)&.quantity || 0
        total_waste_quantity = common_waste_quantity + non_conformity_waste_quantity + global_waste_quantity

        price = consumed_article.product.buy_price || 0

        # When Association is reusable
        if association.reusable == true
          reusable_waste_quantity = wastes.find_or_create_by(product: association.component, waste_type: :reusable)&.quantity || 0
          reusable_waste_warehouse = @current_company&.default_warehouse_reusable_waste || product.default_warehouse
          if reusable_waste_quantity.positive?
            Transaction.create!(
              product: association.component,
              warehouse: reusable_waste_warehouse,
              transaction_type: 'in',
              quantity: reusable_waste_quantity,
              transactorable: user
            )
          end
        end

        # When Association is Flat
        if association.flat && !workorder.nil?
          unless workorder.consumed_article_id.include? association.component_id
            consumed_quantity = association.proportion
            workorder.update(consumed_article_id: workorder.consumed_article_id + [association.component_id])
          end

        # When Association is variable consumption
        elsif association.variable_consumption
          # Notice! we are not adding here the consumed defective quantity
          if consumed_article.quantity.present? && variable_consumed_article_id.present? && variable_consumed_article_id.exclude?(association.component.id)
            consumed_quantity = consumed_article.quantity || (association.proportion * quantity)
          # When we don't know the exact proportion
          else
            update_column(:ot_data, { variable_consumed_article_id: variable_consumed_article_id + [association.component.id] }) if variable_consumed_article_id.exclude?(association.component.id)
            if total_weight.present?
              consumed_quantity = total_weight - total_consumed_quantity_not_variable_consumption
              consumed_quantity = 0 if consumed_quantity.negative?
            else
              consumed_quantity = consumed_article.quantity || (association.proportion * quantity)
            end
          end

        # When Association is standard
        else
          consumed_quantity = calculate_consumed_quantity(association, unit_weight, total_weight)
          total_consumed_quantity_not_variable_consumption += consumed_quantity if association.non_conformity_consumable == true
        end
        # save consumed_article(production needs + sum all component wastes quantity)
        total_consumed_quantity = consumed_quantity.to_f + total_waste_quantity.to_f + scrap_quantity.to_f
        if association.variable_consumption
          total_consumed_quantity = consumed_article.quantity.to_f
          over_consumption = total_consumed_quantity - (association.proportion * quantity)
          loss_rate_formula = Formula.find_by(formula_type: 'ConsumedArticleLossRate')&.formula
          loss_rate = if loss_rate_formula
                        instance_eval(loss_rate_formula)
                      else
                        over_consumption / (association.proportion * quantity)
                      end
        else
          loss_rate = nil
        end

        scrap_rate_formula = Formula.find_by(formula_type: 'ConsumedArticleScrapRate')&.formula
        scrap_rate = if scrap_rate_formula
                       instance_eval(scrap_rate_formula)
                     else
                       (total_waste_quantity / total_consumed_quantity)
                     end

        consumed_article.attributes = { quantity: total_consumed_quantity, scrap_rate: scrap_rate, unit: association.unit, loss_rate: loss_rate }
        consumed_article.save!
        if price > 0 || warehouse_transactions.any?
          allocated_batches_cost = consumed_article.costs
          allocated_batch_quantities = warehouse_transactions.where(product: consumed_article.product).sum(&:quantity)
          unallocated_consumed_article_cost = (total_consumed_quantity - allocated_batch_quantities).to_f * price
          cost = allocated_batches_cost + unallocated_consumed_article_cost
          consumed_article.update_column(:cost, cost)
        end
      end
    end
    update_category_consumed_articles
    save_consumed_electricity
    update_total_cost
  end

  def update_category_consumed_articles
    return unless consumed_articles.any?

    categories = consumed_articles.includes(product: :product_categories).map { |ca| ca.product.product_categories.first }.compact.uniq

    categories.each do |category|
      next unless category

      record = CategoryConsumedArticle.find_or_initialize_by(
        production: self,
        product_category: category
      )

      total_quantity = consumed_articles
                       .joins(:product)
                       .where(products: { id: category.products.pluck(:id) })
                       .sum(:quantity)

      record.quantity = total_quantity
      record.unit = consumed_articles_unit(category)
      record.save!
    end
  end

  def consumed_articles_unit(category)
    consumed_articles
      .joins(:product)
      .where(products: { id: category.products.pluck(:id) })
      .first&.unit
  end

  def calculate_consumed_electricity
    return unless current_company.connected_factory

    energies_cost = {}
    energies_consumption = {}
    ot_energy = Timeseries::OtEnergy.new(current_company.subdomain)

    machine.sensors.by_type('Energy').each do |sensor|
      energy_datapoints = ot_energy.where_consommation(date - duration.hours, date, sensor_id: sensor.id)&.group_by { |point| point['name'] }

      sorted_energy_datapoints = energy_datapoints&.each_with_object({}) do |(key, points), hash|
        hash[key] = points.map { |datapoint| [Time.zone.parse(datapoint['_time']).to_s, datapoint['_value'], datapoint['unit']] }.sort_by { |timestamp, _| timestamp }
      end
      # Determine unit conversion factor
      unit_conversion = if sensor.unit == 'kWh' || (sensor.unit.blank? && current_company.energy_data_unit == 'kWh')
                          1
                        else
                          1000 # For Wh to kWh conversion
                        end

      # Calculate consumption in kWh
      converted_datapoints = sorted_energy_datapoints&.transform_values do |values|
        values.map { |value| [value[0], value[1] / unit_conversion, 'kWh'] }
      end
      # Set consumption values with calculated differences
      energies_consumption[sensor.reference] = converted_datapoints&.each_with_object({}) do |(key, values), hash|
        hash[key] = values.each_with_index.map do |datapoint, index|
          next if index.zero?

          diff = values[index][1] - values[index - 1][1]
          [datapoint[0], diff >= 0 ? diff : values[index][1], datapoint[2]]
        end.compact
      end

      energies_cost[sensor.reference] = (energies_consumption[sensor.reference] || []).sum do |data_point|
        energy_data = data_point[1] || []

        total_energy = energy_data.sum { |point| point[1] || 0 } * (sensor.cost_per_unit || current_company.energy_kwh_cost)

        total_energy
      end
    end
    # Update columns with calculated costs and units
    total_cost = energies_cost.values.sum
    update_column(:consumed_electricity_cost, total_cost)
    update_column(:consumed_electricity_unit, 'kWh')
    energies_consumption
  end

  def save_consumed_electricity
    return unless current_company.connected_factory

    consumed_electricity ||= 0

    calculate_consumed_electricity&.values&.each do |data|
      data&.each do |_name, datapoints|
        consumed_electricity += datapoints.map { |_key, value| value }.sum.round(3)
      end
    end
    update_columns(
      consumed_electricity: consumed_electricity
    )
  end

  def calculate_consumed_quantity(association, proportion, total_weight)
    if WEIGHT_UNITS.include?(association.unit) && total_weight.present? && proportion.present?
      total_weight * association.proportion / (proportion / 1000)
    else
      quantity.to_f * association.proportion
    end
  end

  def apply_company_automation_settings
    Rails.logger.info 'Txxx xxxx xxxxxx'
    return unless complete? || progress?

    Rails.logger.info 'Triggering Final product transaction'

    create_final_product_transactions if current_company.production_auto_sync_final_products_stock
    create_sub_productions_transactions if current_company.production_auto_sync_sub_productions_products_stock
  end

  def remove_related_transactions
    delete_raw_material_transactions if product && warehouse_transactions.where(transaction_type: :out, product_id: bom&.associations&.map(&:component_id)).count > 0
    delete_final_product_transactions if product && warehouse_transactions.where(transaction_type: :in, product: product).count > 0
  end

  def run_important_update_callbacks
    return unless complete? || progress?

    reset_finished_products_transactions
  end

  def check_product_changed?
    return unless saved_changes.include?(:product_id) || saved_changes.include?(:bom_id)

    consumed_articles.destroy_all
    Odoo.active.present? ? on_waste_destroy_callbacks : wastes.destroy_all
  end

  def check_sub_production_changed
    operation.operation_associations.each do |operation_association|
      sub_productions.find_or_create_by(product_id: operation_association.product).update(quantity: operation_association.proportion * quantity)
    end
  end

  def on_waste_destroy_callbacks
    wastes.each do |waste|
      Odoo.active.on_destroy_callbacks(waste)
    end
    wastes.destroy_all
  end

  def productivity_incl_downtimes
    return 'N/A' unless productivity

    # downtime.downtime_issue.rate downtime rate affecting availability
    downtimes_duration_affecting_productivity = downtimes.unplanned_affecting_availabilty.sum { |downtime| downtime.duration * (100 - downtime.downtime_issue.rate) / 100 }
    (productivity * duration / (duration + downtimes_duration_affecting_productivity)).round(2)
  end

  def create_final_product_transactions
    return if sub_productions.any?

    return unless product

    transaction_batch = Batch.create(quantity: quantity, product_id: product_id, number: Batch.number_from_id, printer_id: machine.printer_id, production_date: date || Time.zone.now)
    update_column(:batch_id, transaction_batch.id) if transaction_batch
    target_warehouse_id = product&.default_warehouse_id || current_company.production_auto_sync_final_products_default_warehouse_id
    Transaction.create!(transaction_type: :in, product: product, quantity: quantity, warehouse_id: target_warehouse_id, transactionable_type: 'Production', transactionable_id: id, user_id: user.id, date: date || Time.zone.now, transactorable_type: 'User', transactorable_id: user.id, batch: transaction_batch)
  end

  def create_sub_productions_transactions
    sub_productions.each do |sub_production|
      transaction_batch = Batch.new(quantity: sub_production.quantity, product_id: sub_production.product_id, number: Batch.number_from_id, printer_id: machine.printer_id, production_date: date || Time.zone.now)
      update_column(:batch_id, transaction_batch.id) if transaction_batch

      target_warehouse_id = sub_production.product&.default_warehouse_id || current_company.production_auto_sync_final_products_default_warehouse_id
      Transaction.create!(transaction_type: :in, product: sub_production.product, quantity: sub_production.quantity, warehouse_id: target_warehouse_id, transactionable_type: 'Production', transactionable_id: id, user_id: user.id, date: date || Time.zone.now, transactorable_type: 'User', transactorable_id: user.id, batch: transaction_batch)
    end
  end

  def delete_final_product_transactions
    warehouse_transaction = warehouse_transactions.find_by(product: product)&.destroy
  end

  # Move this function to consumed_articles
  def delete_raw_material_transactions
    bom&.associations.includes(:component).find_each do |association|
      warehouse_transactions.where(product: association.component)&.each(&:destroy)
    end
  end

  def reset_finished_products_transactions
    return unless warehouse_transactions.where(transaction_type: :in, product: product).count > 0

    transaction = warehouse_transactions.where(transaction_type: :in, product: product).first
    transaction.update(quantity: quantity)
  end

  # Move this function to consumed_articles
  def reset_raw_material_transactions
    return unless warehouse_transactions.where(transaction_type: :out).count > 0

    Transaction.transaction do
      warehouse_transactions.where(transaction_type: :out).find_each do |transaction|
        association = bom&.associations&.find_by(component_id: transaction.product_id)
        waste_quantity = wastes.find_by(product: association.component)&.quantity || 0
        transaction_quantity = (quantity * association.proportion) + waste_quantity + (defective_quantity * association.proportion)
        transaction.update(quantity: transaction_quantity)
      end
    end
  end

  def calculate_quality_and_performance_and_global_waste
    return unless complete? || progress?

    calculate_quality
    calculate_performance
    calculate_productivity
    calculate_global_waste
  end

  def update_total_cost
    update_column(:cost, calculate_total_cost)
    workorder&.update_cost
  end

  def calculate_total_cost
    (consumed_electricity_cost || 0) + calculate_machine_cost + operator_allocations_cost + raw_material_cost + downtime_machine_cost
  end

  def calculate_machine_cost
    (machine.share_per_hour || 0) * duration
  end

  def raw_material_cost
    consumed_articles.sum { |consumed_article| consumed_article.cost.to_f }
  end

  def downtime_machine_cost
    downtimes.sum { |downtime| downtime.duration.to_f * downtime.machine&.share_per_hour.to_f }
  end

  def operator_allocations_cost
    operator_allocations.sum(&:calculate_cost)
  end

  def calculate_productivity
    productivity_formula = Formula.find_by(formula_type: 'Productivity')&.formula
    if productivity_formula
      productivity = instance_eval(productivity_formula)
    else
      operation_machine = find_operation_machine
      productivity = if operation_machine&.capacity && quantity && duration && duration != 0
                       quantity.to_f / (operation_machine.capacity * duration)
                     end
    end

    update_column(:productivity, (productivity.to_f * 100).round(2)) if productivity
  end

  def calculate_quality
    quality_formula = Formula.find_by(formula_type: 'Quality')&.formula

    quality = if quality_formula
                instance_eval(quality_formula)
              elsif defective_weight.to_f.positive?
                total_weight&.positive? ? (total_weight.to_f / (defective_weight.to_f + total_weight)) : 0
              else
                total_quantity.zero? ? 0 : (quantity.to_f / total_quantity)
              end

    update_column(:quality, (quality * 100).round(2))
  end

  def calculate_performance
    performance_formula = Formula.find_by(formula_type: 'Performance')&.formula
    operation_machine = find_operation_machine
    performance = if performance_formula
                    instance_eval(performance_formula)
                  else
                    operation_machine ? total_quantity / (operation_machine.capacity * duration) : nil
                  end

    update_column(:performance, (performance * 100).round(2)) if performance
  end

  def calculate_quantity
    quantity_formula = Formula.find_by(formula_type: 'Quantity')&.formula
    new_quantity = quantity_formula.present? ? instance_eval(quantity_formula) : quantity
    new_quantity ||= sub_productions.sum(:quantity) if quantity.nil? && sub_productions.any?
    update_column(:quantity, new_quantity) if new_quantity
  end

  def calculate_global_waste
    global_waste_formula = Formula.find_by(formula_type: 'GlobalWasteQuantity')&.formula
    global_waste_quantity = instance_eval(global_waste_formula) if global_waste_formula.present?
    update_column(:global_waste, global_waste_quantity) if global_waste_quantity
  end

  def find_operation_machine
    OperationsMachine.find_by(machine: machine, operation: operation || product&.default_operation)
  end

  def total_quantity
    quantity.to_f + defective_quantity.to_f
  end

  def produced_quantity_between(date_since, date_till)
    Production.joins(:product).where('productions.date BETWEEN ? AND ?', date_since, date_till).where('products.is_final_product = ?', true)
  end

  def on_destroy_integrations_callbacks
    return unless Make.active.exists? || Serverless.active.exists?

    Integration.on_destroy_callbacks(self)
  end

  def forumla_validation
    validation_formula = Formula.find_by(formula_type: 'Validation')&.formula
    instance_eval(validation_formula) if validation_formula
  end

  def consumed_articles_attributes=(attrs)
    attrs.each do |_i, ca_attrs|
      ca = consumed_articles.find { |c| c.id == ca_attrs[:id].to_i } || consumed_articles.build
      decorated = CustomPropertyDecorator.new(ca)
      decorated.assign_attributes(ca_attrs)
    end
  end

  def assign_quality_defects
    if product_id
      QualityCheck.where(machine_id: machine_id, product_id: product_id, checkable_id: workorder_id, production_id: nil, control_type: '0').update_all(production_id: id)
    elsif sub_productions.any?
      sub_productions.each do |sub_production|
        QualityCheck.where(machine_id: machine_id, product_id: sub_production.product_id, checkable_id: sub_production.workorder_id, production_id: nil, control_type: '0').update_all(production_id: id)
      end
    else
      QualityCheck.where(machine_id: machine_id, checkable_id: workorder_id, operation_id: operation_id, production_id: nil, control_type: '0').update_all(production_id: id)
    end
  end
end
