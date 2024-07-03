class AddShiftIdToDowntimes < ActiveRecord::Migration[6.1]
  def change
    add_reference :downtimes, :shift, foreign_key: true
    add_reference :productions, :shift, foreign_key: true
  end
end
