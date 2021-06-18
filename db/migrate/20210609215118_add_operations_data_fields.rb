class AddOperationsDataFields < ActiveRecord::Migration[5.2]
  def change
    add_column :workorders, :uuid, :uuid, default: 'uuid_generate_v4()', null: false
    add_column :workorders, :parent_uuid, :uuid
    add_column :workorders, :starting_datetime_deadline, :datetime
    add_column :operations_machines, :setup_time, :float, default: 0.0
    add_column :operations_machines, :recurring_setup_time, :boolean, default: false

    add_index :workorders, :uuid, unique: true
    add_index :workorders, :parent_uuid
  end
end
