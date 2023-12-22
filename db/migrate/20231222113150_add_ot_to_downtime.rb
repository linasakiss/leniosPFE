class AddOtToDowntime < ActiveRecord::Migration[6.1]
  def change
    add_column :downtimes, :ot_data, :jsonb, null: false, default: {}
  end
end
