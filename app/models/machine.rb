class Machine < ApplicationRecord
  include ActionView::Helpers::DateHelper
  include TenantUtils
  include RailsSortable::Model

  belongs_to :company, optional: true
  has_many :workorders, -> { order(status: :desc, step: :asc, updated_at: :asc) }, dependent: :nullify, inverse_of: :machine
  has_many :productions, dependent: :nullify
  has_many :downtimes, dependent: :destroy
  has_many :operations_machines, dependent: :destroy

  validates :name, presence: true
  validates :name, uniqueness: true
  validates :reference, uniqueness: { allow_blank: true }

  set_sortable :sort, without_updating_timestamps: true

  default_scope { where(deleted: false) }
  scope :with_both, -> { unscope(where: :deleted) }
  # negating the default_scope
  scope :deleted_machine, -> { with_both.where(deleted: true) }

  def self.filtred_params(params)
    return (current_scope || self) if params.nil?

    result = current_scope || self

    if params[:search].present?
      result = result.where('name ILIKE :search OR description ILIKE :search', search: "%#{params[:search].strip}%")
    end

    result
  end

  def products
    operations_machines.map(&:product)
  end

  def last_estimated_ending_workorder
    workorders.where.not(estimated_finish_datetime: nil).order(estimated_finish_datetime: :asc).last
  end

  def self.smart_find(identifier)
    if /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/.match?(identifier.to_s.downcase)
      find_by(uuid: identifier.to_s.downcase)
    elsif /^\d+/.match?(identifier.to_s.downcase)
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
end
