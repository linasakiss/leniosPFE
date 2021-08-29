class AddDataToWorkorders < ActiveRecord::Migration[5.2]
  def change
    add_column :workorders, :step, :integer
    add_column :workorders, :data, :jsonb, null: false, default: '{}'
  end
end
