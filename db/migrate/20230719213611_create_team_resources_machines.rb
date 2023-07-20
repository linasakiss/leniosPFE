class CreateTeamResourcesMachines < ActiveRecord::Migration[6.1]
  def change
    create_table :team_resources_machines do |t|
      t.references :team_resource, null: false, foreign_key: true
      t.references :machine, null: false, foreign_key: true

      t.timestamps
    end
  end
end
