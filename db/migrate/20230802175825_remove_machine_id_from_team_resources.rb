class RemoveMachineIdFromTeamResources < ActiveRecord::Migration[6.1]
  def change
    remove_column :team_resources, :machine_id, :references
  end
end
