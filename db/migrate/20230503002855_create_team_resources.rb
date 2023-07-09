class CreateTeamResources < ActiveRecord::Migration[6.1]
  def change
    create_table :team_resources do |t|
      t.references :function, null: false, foreign_key: true
      t.integer :number
      t.references :machine, null: false, foreign_key: true
      t.references :team, null: false, foreign_key: true

      t.timestamps
    end
  end
end
