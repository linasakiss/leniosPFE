class FixOldGoals < ActiveRecord::Migration[5.2]
  def up
    fix_old_goals
  end

  def down; end

  private

  def fix_old_goals
    Goal.all.each do |goal|
      goal.update(year: Time.zone.now.year, month: Time.zone.now.month)
    end
  end
end
