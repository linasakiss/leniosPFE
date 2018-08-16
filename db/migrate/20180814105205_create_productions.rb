class CreateProductions < ActiveRecord::Migration[5.2]
  def change
    create_table :productions do |t|
      t.float :quantity
      t.float :duration
      t.references :product, foreign_key: true
      t.references :user, foreign_key: true
      t.references :company, foreign_key: true
      t.references :order, foreign_key: true
      t.references :machine, foreign_key: true

      t.timestamps
    end
  end
end
