class CreateSubProduction < ActiveRecord::Migration[6.1]
  def change
    create_table :sub_productions do |t|
      t.references :product, foreign_key: true
      t.float :quantity
      t.references :production, foreign_key: true
      t.references :operation, foreign_key: true
      t.string :unit
      t.timestamps
    end
  end
end
