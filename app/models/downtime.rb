class Downtime < ApplicationRecord
  belongs_to :downtime_issue
  belongs_to :machine
  belongs_to :user

  has_many :downtimes_workorders, dependent: :destroy
  has_many :workorders, through: :downtimes_workorders, dependent: :destroy

  validates :duration, presence: true
  validates :end_datetime, presence: true

  scope :recent, -> { where('end_datetime >= ?', Time.zone.today.beginning_of_day) }
  scope :unplanned, -> { where(planned: false) }
  scope :planned, -> { where(planned: true) }
  scope :unplanned_affecting_availabilty, -> { includes(:downtime_issue).where(planned: false, downtime_issues: { oee_type: :affecting_availability }) }
  scope :unplanned_affecting_performance, -> { includes(:downtime_issue).where(planned: false, downtime_issues: { oee_type: :affecting_performance }) }

  after_create :associate_workorders

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    result = result.where('end_datetime >= ?', params[:since]) if params[:since]

    result = result.where('end_datetime <= ?', params[:till]) if params[:till]

    result = result.where(user_id: params[:user_id]) if params[:user_id]

    result
  end

  def associate_workorders
    workorders << machine.workorders
  end

  def self.parse_duration_to_float(hh, mm)
    minutes_in_decimal = mm / 60.0
    (hh + minutes_in_decimal).round(2)
  end

  def human_readable_duration
    hours = duration.floor
    minutes = ("0.#{duration.to_s.split(/[.,]/).last}"&.to_f * 60).round
    "#{hours} h #{minutes} m"
  end
end
