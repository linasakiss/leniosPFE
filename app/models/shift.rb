require 'tod/core_extensions'

class Shift < ApplicationRecord
  validates :name, presence: true
  validates :from, presence: true
  validates :to, presence: true

  scope :undeleted_shift, -> { where(deleted: false) }
  scope :deleted_shift, -> { where(deleted: true) }

  def self.current
    which_shift?(Time.current)
  end

  def duration
    if to < from
      part1_duration = Time.zone.parse('24:00') - from
      part2_duration = to - Time.zone.parse('00:00')
      total_duration = part1_duration + part2_duration
    else
      total_duration = to - from
    end
    total_duration / 3600
  end

  def self.which_shift?(time)
    undeleted_shift.find_each do |shift|
      tod_shift = Tod::Shift.new(
        shift.tod_from,
        shift.tod_to
      )
      current_time_hours = (time - 1.second).strftime('%H').to_i
      current_time_minutes = (time - 1.second).strftime('%H').to_i
      return shift if tod_shift.include?(Tod::TimeOfDay.new(current_time_hours, current_time_minutes))
    end
    nil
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

  def soft_delete
    update(deleted: true)
    update(name: "#{name} (#{I18n.t('activerecord.attributes.shift.shift_deleted')})")
  end
end
