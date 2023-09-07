class AddDeletedToShifts < ActiveRecord::Migration[6.1]
  def change
    add_column :shifts, :deleted, :boolean, default: false
  end
end
