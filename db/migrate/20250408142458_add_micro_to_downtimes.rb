class AddMicroToDowntimes < ActiveRecord::Migration[6.1]
  def change
    add_column :downtimes, :micro, :boolean, default: false
  end
end
