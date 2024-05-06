class CreateQualityChecks < ActiveRecord::Migration[6.1]
  def change
    create_table :quality_checks do |t|
      t.datetime :dateTime
      t.boolean :conform
      t.string :note
      t.string :value
      t.integer :production_id
      t.references :quality_defect, null: false, foreign_key: true
      t.references :workorder, null: false, foreign_key: true
      t.references :product, null: false, foreign_key: true
      t.references :machine, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.timestamps
    end
  end
end
