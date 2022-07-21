class AddStatusToProductions < ActiveRecord::Migration[5.2]
  def change
    add_column :productions, :status, :integer, default: 0
    add_column :downtimes, :status, :integer, default: 0
    add_column :productions, :ot_data, :jsonb, null: false, default: {}
  end
end
