class AddControlAgentToQualitychecks < ActiveRecord::Migration[6.1]
  def change
    add_column :quality_checks, :control_agent, :string
    add_column :quality_checks, :comment, :string
    add_column :quality_checks, :status, :integer
  end
end
