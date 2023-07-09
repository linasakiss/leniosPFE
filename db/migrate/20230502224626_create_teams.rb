class CreateTeams < ActiveRecord::Migration[6.1]
  def change
    create_table :teams do |t|
      t.string :name
      t.boolean :archived, default: false
      t.references :shift, foreign_key: true
      t.references :area, foreign_key: true
      t.datetime :valid_from
      t.datetime :valid_till

      t.timestamps
    end
  end
end
