class Downtime < ApplicationRecord
  enum status: { complete: 0, open: 1, active: 2 }
  include Storext.model

  store :ot_data, coder: JSON

  store_attributes :ot_data do
    origin String, default: ''
  end
  belongs_to :downtime, class_name: 'Downtime', foreign_key: 'parent_downtime_id', optional: true, inverse_of: :sub_downtimes
  has_many :sub_downtimes, class_name: 'Downtime', foreign_key: 'child_downtime_id', dependent: :destroy, inverse_of: :downtime
  belongs_to :downtime_issue, optional: true
  belongs_to :machine
  belongs_to :user, optional: true
  belongs_to :downtime_category, optional: true
  belongs_to :shift, optional: true
  has_many :downtimes_workorders, dependent: :destroy
  has_many :workorders, through: :downtimes_workorders, dependent: :destroy

  validates :duration, presence: true
  validates :end_datetime, presence: true
  validates :user, presence: true, if: -> { complete? }
  validates :downtime_issue, presence: true, if: -> { complete? }

  scope :normal_downtime, -> { where(micro: false) } # not micro downtime
  scope :recent, -> { normal_downtime.where('end_datetime >= ?', Time.zone.today.beginning_of_day) }
  scope :unplanned, -> { normal_downtime.where(planned: false) }
  scope :planned, -> { normal_downtime. where(planned: true) }
  scope :unplanned_affecting_availabilty, -> { normal_downtime.includes(:downtime_issue).where(planned: false, downtime_issues: { rate: 0..100 }) }
  scope :micro, -> { where(micro: true) }
  scope :micro_and_open, -> { where(micro: true, status: :open) }

  after_create :associate_workorders
  after_commit :update_planned, :assign_shift, :calculate_planned_duration, :check_downtime_status, on: %i[create update]

  has_paper_trail

  def started_at
    end_datetime - duration.hours
  end

  def finished_at
    end_datetime
  end

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self
    result = result.normal_downtime unless result == micro
    if params[:since] || params[:till]
      company = Company.find_by(subdomain: Apartment::Tenant.current)

      result = result.where('end_datetime > ?', params[:since] + company.working_day_hours_shifting.hours) if params[:since]

      result = result.where('end_datetime <= ?', params[:till] + 0.000000001.seconds + company.working_day_hours_shifting.hours) if params[:till]
    end

    result = result.where(user_id: params[:user_id]) if params[:user_id]

    result = result.where(status: params[:status]) if params[:status]

    result = result.where(machine_id: params[:machine_id]) if params[:machine_id]

    result = result.where(downtime_issue_id: params[:downtime_issue_id]) if params[:downtime_issue_id]

    result = result.where(planned: params[:planned]) if params[:planned]

    result = result.where(shift_id: params[:shift_id]) if params[:shift_id]

    result
  end

  def update_planned
    current_company = Company.find_by(subdomain: Apartment::Tenant.current)
    return if downtime_category.blank?

    if current_company.allow_planned_downtime == false
      update_column(:planned, false)
    else
      update_column(:planned, downtime_category.planned)
    end
  end

  def associate_workorders
    return unless complete?

    workorders << machine.current_production_workorders if origin.nil?
  end

  def assign_shift
    return unless Shift.any?

    update_column(:shift_id, Shift.which_shift?(end_datetime).id) unless Shift.which_shift?(end_datetime).nil?
  end

  def self.parse_duration_to_float(hh, mm)
    minutes_in_decimal = mm / 60.0
    (hh + minutes_in_decimal).round(2)
  end

  def calculate_planned_duration
    machine_downtime_config = downtime_issue&.downtime_issue_configs&.where(machine_id: machine.id)&.first
    return unless machine_downtime_config && ((duration * 60) > machine_downtime_config.duration && planned?)

    duration = self.duration - (machine_downtime_config.duration / 60)
    child_downtime = Downtime.create(duration: duration, end_datetime: end_datetime, machine_id: machine_id, user_id: user_id, downtime_issue_id: downtime_issue_id, parent_downtime_id: id)
    update(duration: (machine_downtime_config.duration / 60), child_downtime_id: child_downtime.id)
  end

  def human_readable_duration
    total_minutes = (duration * 60).round
    hours = total_minutes / 60
    minutes = total_minutes % 60
    "#{hours} h #{minutes} m"
  end

  def check_downtime_status
    update_column(:micro, false) if micro? && machine.downtime_threshold_in_hours && duration >= machine.downtime_threshold_in_hours.to_f
  end
end
