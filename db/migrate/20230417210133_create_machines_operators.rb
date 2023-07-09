class CreateMachinesOperators < ActiveRecord::Migration[6.1]
  def change
    create_table :machines_operators do |t|
      t.references :machine, null: false, foreign_key: true
      t.references :operator, null: false, foreign_key: true

      t.timestamps
    end
  end
end
