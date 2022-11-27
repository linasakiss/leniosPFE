# frozen_string_literal: true

class ScheduleOtProcess < ActiveRecord::Migration[6.1]
  def up
    OtProcess.schedule!
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
