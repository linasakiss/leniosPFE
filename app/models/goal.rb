class Goal < ApplicationRecord
  include Storext.model
  store :settings, coder: JSON
  GOAL_TYPES = %w[production_quantity warehouse_in_quantity].freeze

  belongs_to :goalable, polymorphic: true

  after_commit :calculate_current_achievement, on: %i[create update]

  enum goal_type: { production_quantity: 0, warehouse_in_quantity: 1 }
  enum goal_timeframe: { daily: 0, weekly: 1, monthly: 2, yearly: 5 }

  validates :target, presence: true
  validates :goal_type, presence: true, inclusion: { in: GOAL_TYPES }

  store_attributes :settings do
    compare_last_year Boolean, default: true
  end

  def self.current
    where(year: Time.zone.now.year, month: Time.zone.now.month, day: Time.zone.now.day).or(
      where(year: Time.zone.now.year, week: Time.zone.now.strftime('%U').to_i).or(
        where(year: Time.zone.now.year, month: Time.zone.now.month)
      )
    )
  end

  def current?
    year == Time.zone.now.year && month == Time.zone.now.month ? true : false
  end

  def current_cumulative_value
    case goal_type
    when 'production_quantity'
      Production.where(product_id: goalable.products.pluck(:id)).where('date >= ? AND date <= ?', DateTime.new(year, 1).beginning_of_month, DateTime.new(year, month).end_of_month).sum(:quantity)
    when 'warehouse_in_quantity'
      Transaction.where(transaction_type: 0, product_id: goalable.products.pluck(:id)).where('date >= ? AND date <= ?',  DateTime.new(year, 1).beginning_of_month, DateTime.new(year, month).end_of_month).sum(:quantity)
    end
  end

  def last_year_value
    "Goals::#{goal_type.to_s.camelcase}".constantize.new(self).last_year_value
  end

  def last_year_cumulative_value
    Goal.where(goalable: goalable, goal_timeframe: goal_timeframe, goal_type: goal_type, year: (Time.zone.now.end_of_year - 1.year).year).sum(:current_achievement)
  end

  def cumulative_target
    case goal_timeframe.to_sym
    when :daily
      Goal.where(goalable: goalable, goal_timeframe: goal_timeframe, goal_type: goal_type, year: year).where('day <= ? AND month <= ?', day, month).sum(:target)
    when :weekly
      Goal.where(goalable: goalable, goal_timeframe: goal_timeframe, goal_type: goal_type, year: year).where('week <= ?', week).sum(:target)
    when :monthly
      Goal.where(goalable: goalable, goal_timeframe: goal_timeframe, goal_type: goal_type, year: year).where('month <= ?', month).sum(:target)
    when :yearly
      target
    else
      0
    end
  end

  def calculate_current_achievement
    case goal_timeframe.to_sym
    when :daily
      # TO DO
    when :weekly
      # TO DO
    when :monthly
      current_achievement = Production.where(product_id: goalable.products.pluck(:id)).where('date >= ? AND date <= ?', DateTime.new(year, month).beginning_of_month, DateTime.new(year, month).end_of_month).sum(:quantity) if goal_type == 'production_quantity'
      current_achievement = Transaction.where(transaction_type: 0, product_id: goalable.products.pluck(:id)).where('date >= ? AND date <= ?', DateTime.new(year, month).beginning_of_month, DateTime.new(year, month).end_of_month).sum(:quantity) if goal_type == 'warehouse_in_quantity'
    when :yearly
      # TO DO
    else
      0
    end
    update_column(:current_achievement, current_achievement)
  end
end
