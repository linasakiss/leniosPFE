class CreateIterations < ActiveRecord::Migration[6.1]
  def change
    create_table :iterations do |t|
      t.integer :number, default: 0
      t.float :quantity
      t.references :workorder, null: false, foreign_key: true

      t.timestamps
    end
  end
end
