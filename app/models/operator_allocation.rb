require 'tod/core_extensions'

class OperatorAllocation < ApplicationRecord
  belongs_to :operator
  belongs_to :function
  belongs_to :shift, optional: true

  has_many :operator_allocations_machines, dependent: :destroy
  has_many :machines, through: :operator_allocations_machines

  validates :to, presence: true
  validates :from, presence: true

  after_commit :calculate_duration, on: %i[create update]

  def self.filtered_params(params)
    result = current_scope || self

    return result if params.nil?

    result = result.joins(:product, :machine).where('products.name ILIKE :search OR machines.name ILIKE :search OR productions.number ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?

    return unless params[:since] || params[:till]

    company = Company.find_by(subdomain: Apartment::Tenant.current)

    result = result.where('operator_allocations.from >= ?', params[:since] + company.working_day_hours_shifting.hours) if params[:since]

    result = result.where('operator_allocations.to <= ?', params[:till] + company.working_day_hours_shifting.hours) if params[:till]

    result = result.where(operator_id: params[:operator_id]) if params[:operator_id]

    result = result.where(shift_id: params[:shift_id]) if params[:shift_id]

    result = result.where(function_id: params[:function_id]) if params[:function_id]

    result
  end

  def area_id
    machines&.first&.area_id
  end

  def calculate_duration
    duration = (to - from) / 3600.0
    update_column(:duration, duration)
  end

  def calculate_cost
    ((to - from) / 3600.0) * operator.hourly_labor_cost.to_f
  end

  def operators
    Operator.includes(:machines_operators).where(machines_operators: { machine_id: machine_id }, function_id: function_id)
  end

  def display_from_to
    "#{from.strftime('%H:%M')} - #{to.strftime('%H:%M')}"
  end

  def tod_from
    Tod::TimeOfDay.new(from.strftime('%H').to_i, from.strftime('%M').to_i)
  end

  def tod_to
    Tod::TimeOfDay.new(to.strftime('%H').to_i, to.strftime('%M').to_i)
  end

  def current_from
    Time.zone.today.at tod_from
  end

  def current_to
    Time.zone.today.at tod_to
  end

  def from_on_date(date)
    Date.parse(date&.to_s).at tod_from
  end

  def to_on_date(date)
    Date.parse(date&.to_s).at tod_to
  end
end
