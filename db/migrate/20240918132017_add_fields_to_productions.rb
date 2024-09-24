class AddFieldsToProductions < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :validation_agent_id, :integer
    add_column :productions, :comment, :string
    add_column :productions, :report_status, :integer
  end
end
