class Goal < ApplicationRecord
  include Storext.model
  store :settings, coder: JSON

  belongs_to :goalable, polymorphic: true

  enum goal_type: { production_quantity: 0 }
  enum goal_timeframe: { daily: 0, weekly: 1, monthly: 2, yearly: 5 }

  validates :target, presence: true

  store_attributes :settings do
    year Integer, default: 2021
    compare_last_year Boolean, default: true
  end

  def current_value
    "Goals::#{goal_type.to_s.camelcase}".constantize.new(self).current_value
  end

  def current_cumulative_value
    "Goals::#{goal_type.to_s.camelcase}".constantize.new(self).current_cumulative_value
  end

  def last_year_value
    "Goals::#{goal_type.to_s.camelcase}".constantize.new(self).last_year_value
  end

  def last_year_cumulative_value
    "Goals::#{goal_type.to_s.camelcase}".constantize.new(self).last_year_cumulative_value
  end

  def cumulative_target
    case goal_timeframe.to_sym
    when :daily
      target * Time.zone.today.yday
    when :weekly
      target * Time.now.strftime('%U').to_i
    when :monthly
      target * Time.zone.now.month
    when :yearly
      target
    else
      0
    end
  end
end
