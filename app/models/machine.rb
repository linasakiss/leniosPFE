require_relative 'timeseries/ot_energy'

class Machine < ApplicationRecord
  include ActionView::Helpers::DateHelper
  include TenantUtils
  include RailsSortable::Model
  include Storext.model

  store :customized_machine, coder: JSON
  store :settings, coder: JSON

  belongs_to :company, optional: true
  belongs_to :area, optional: true
  belongs_to :printer, optional: true

  has_many :workorders, -> { order(status: :desc, step: :asc, updated_at: :asc) }, dependent: :nullify, inverse_of: :machine
  has_many :productions, dependent: :nullify
  has_many :downtimes, dependent: :nullify
  has_many :operations_machines, dependent: :destroy
  has_many :sensors, dependent: :nullify
  has_many :scales, dependent: :nullify
  has_many :dashboard_panels, dependent: :destroy
  has_many :printers, as: :printed_by, dependent: :nullify, inverse_of: :printed_by # unused
  has_many :origin_stock_pickings, as: :origin_location, class_name: 'StockPicking', dependent: :destroy, inverse_of: :origin_location
  has_many :destination_stock_pickings, as: :destination_location, class_name: 'StockPicking', dependent: :destroy, inverse_of: :destination_location
  has_many :destination_locations, as: :documentable, dependent: :destroy, inverse_of: :documentable
  has_many :origin_locations, as: :documentable, dependent: :destroy, inverse_of: :documentable

  has_many :machines_operators, dependent: :destroy
  has_many :operators, through: :machines_operators, inverse_of: :machines
  has_many :operator_allocations, dependent: :nullify
  has_many :operator_allocations_machines, dependent: :nullify

  has_many :origin_stock_pickings, as: :origin_location, class_name: 'StockPicking', dependent: :destroy, inverse_of: :origin_location
  has_many :destination_stock_pickings, as: :destination_location, class_name: 'StockPicking', dependent: :destroy, inverse_of: :destination_location

  validates :name, presence: true
  validates :name, uniqueness: true
  validates :reference, uniqueness: { allow_blank: true }
  validates :oee, :ooe, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 },
                        allow_nil: true
  validates :opening_time, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :planned_time, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :non_conformity_threshold, numericality: { greater_than_or_equal_to: 0, less_than_or_equal_to: 100 }, allow_nil: true
  set_sortable :sort, without_updating_timestamps: true

  scope :undeleted_machine, -> { where(deleted: false) }
  scope :with_both, -> { unscope(where: :deleted) }
  # negating the default_scope
  scope :deleted_machine, -> { with_both.where(deleted: true) }
  after_create :set_default_panels

  store_attributes :settings do
    downtime_threshold Integer, default: 15
    micro_downtime_threshold Float, default: 0
    color String, default: ''
    ot_counter_job_enqued Boolean, default: false
    add_production Boolean, default: true
    add_downtime Boolean, default: true
    add_chrono_downtime Boolean, default: true
    add_downtime_category Boolean, default: true
    add_global_production Boolean, default: true
  end

  def set_default_panels
    dashboard_panels.create(title: I18n.t('manufacturing.partials.machine_shape'), css_class: 'col-span-3', path: 'panel_machine_shape_machine_path')
    dashboard_panels.create(title: I18n.t('manufacturing.partials.workorders'), css_class: 'col-span-9', path: 'panel_workorder_panel_machine_path')
    dashboard_panels.create(title: I18n.t('manufacturing.partials.kpis'), css_class: 'col-span-12', path: 'panel_kpi_machine_path')
    dashboard_panels.create(title: I18n.t('manufacturing.partials.ratio'), css_class: 'col-span-3', path: 'panel_ratio_consumed_energy_per_quantity_machine_path')
    dashboard_panels.create(title: I18n.t('manufacturing.partials.energy_diagram'), css_class: 'col-span-6', path: 'panel_energy_sensor_machine_path')
    dashboard_panels.create(title: I18n.t('manufacturing.partials.sensors_values'), css_class: 'col-span-3', path: 'panel_sensor_value_machine_path')
  end

  def current_operator_allocations
    OperatorAllocation.joins(:operator_allocations_machines)
                      .where(operator_allocations_machines: { machine_id: id })
                      .distinct.where('operator_allocations.from <= ? AND operator_allocations.to > ?', Time.current, Time.current)
  end

  def flow_sensors
    sensors.where(type: 'Flow')
  end

  def counter_sensors
    sensors.where(type: 'Counter')
  end

  def downtime_threshold_in_hours
    (downtime_threshold.to_f / 60)
  end

  def micro_downtime_threshold_in_hours
    micro_threshold = micro_downtime_threshold.to_f

    return nil if micro_threshold.zero?

    micro_threshold / 60
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ILIKE :search OR description ILIKE :search', search: "%#{params[:search].strip}%")
    end

    result
  end

  def calculate_consumed_electricity(date_since, date_till, params = {})
    current_company = Company.find_by(subdomain: Apartment::Tenant.current)
    return unless current_company.connected_factory

    ot_energy = Timeseries::OtEnergy.new(current_company.subdomain)
    energy_datapoints = ot_energy.where_consommation(date_since, date_till, params)&.group_by { |point| point['name'] }
    sorted_energy_datapoints = energy_datapoints&.each_with_object({}) do |object, hash|
      hash[object[0]] = object[1].map { |energy_datapoint| [Time.zone.parse(energy_datapoint['_time']).to_s, energy_datapoint['_value'], energy_datapoint['unit']] }.sort_by { |timestamp, _value| timestamp }
    end

    if current_company.energy_data_unit == 'kWh'
      sorted_energy_datapoints = sorted_energy_datapoints&.transform_values do |values|
        values.map { |value| [value[0], value[1] / 1000.0, 'kWh'] }
      end
    end

    sorted_energy_datapoints&.each_with_object({}) do |object, hash|
      hash[object[0]] = object[1].each_with_index.map do |energy_datapoint, index|
        if index.zero?
          nil
        else
          diff = object[1][index][1] - object[1][index - 1][1]
          if diff >= 0
            [energy_datapoint[0], diff.round(2), energy_datapoint[2]]
          else
            [energy_datapoint[0], object[1][index][1], energy_datapoint[2]]
          end
        end
      end.compact
    end
  end

  def current_production_workorders
    current_wos = workorders.where(status: %w[production stopping paused])
    return current_wos if current_wos.any?

    return [workorders.first] if workorders.first

    []
  end

  def products
    operations_machines.map(&:product)
  end

  def last_estimated_ending_workorder
    workorders.where.not(estimated_finish_datetime: nil).order(estimated_finish_datetime: :asc).last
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

  def available_at
    unless last_estimated_ending_workorder
      Time.use_zone(current_company.timezone) do
        return Time.zone.now
      end
    end

    last_estimated_ending_workorder.estimated_finish_datetime
  end

  def available_in
    return 'N/A' unless available_at

    Time.use_zone(current_company.timezone) do
      available_at - Time.zone.now
    end
  end

  def available_in_human_readable
    return 'N/A' if available_in.is_a?(String)

    distance_of_time_in_words(available_in)
  end

  def re_estimte_workorders_finish_datetimes!
    workorders.delete_all_estimated_finish_datetime!
    workorders.each do |wo|
      wo.estimate_finish_datetime!(available_at)
    end
  end

  def machine_next_available_step
    workorders.maximum(:step).present? ? (workorders.maximum(:step) + 1) : 0
  end

  def soft_delete
    update(deleted: true)
    update(name: "#{name} machine_deleted ")
  end

  # APS Features

  def next_available_times
    wos = Workorder.where(machine_id: id).where('planned_finish_datetime >= ?', Time.zone.now).order!(planned_finish_datetime: :asc)
    times = {}
    if wos.any?
      available_duration_from_now = ((wos.first.planned_start_datetime - Time.zone.now) / 1.hour).round(3)
      times[Time.zone.now] = available_duration_from_now if available_duration_from_now.positive?
      wos.each_with_index do |wo, index|
        next_wo = wos[index + 1]
        if next_wo
          available_duration = ((next_wo.planned_start_datetime - wo.planned_finish_datetime) / 1.hour).round(3)

          times[wo.planned_finish_datetime] = available_duration if available_duration.positive?
        else
          times[wo.planned_finish_datetime] = Float::INFINITY
        end
      end
    else
      times[Time.zone.now] = Float::INFINITY
    end
    times
  end

  def next_available_timeslot(duration = 8)
    next_available_times.select { |_starting_time, available_duration| available_duration >= duration }&.first&.first
  end
end
