class Production < ApplicationRecord
  include WithUUID

  belongs_to :product
  belongs_to :user
  belongs_to :company, optional: true
  belongs_to :order, optional: true
  belongs_to :machine, optional: true
  belongs_to :workorder, optional: true

  has_many :wastes, dependent: :destroy
  accepts_nested_attributes_for :wastes, reject_if: lambda { |attributes| attributes['quantity'].to_f.zero? }

  has_paper_trail on: [:update]

  validates :quantity, presence: true
  validates :quantity, numericality: { greater_than: 0.0 }
  validates :duration, presence: true

  validates_associated :wastes

  after_save :check_date

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    result = result.joins(:product, :machine).where('products.name ILIKE :search OR machines.name ILIKE :search', search: "%#{params[:search].strip}%") if params[:search].present?

    result = result.where("productions.date >= ?", params[:since]) if params[:since]

    result = result.where("productions.date <= ?", params[:till]) if params[:till]

    result = result.where(user_id: params[:user_id]) if params[:user_id]

    result = result.where(machine_id: params[:machine_id]) if params[:machine_id]

    result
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

  def human_readable_labor_time
    hours = labor_time.floor
    minutes = ("0.#{labor_time.to_s.split(/[.,]/).last}"&.to_f * 60).round
    "#{hours} h #{minutes} m"
  end

  def check_date
    update(date: Time.zone.now) if date.nil?
  end

  def date
    super&.strftime('%d %b, %Y')
  end
end

