class CreateWastes < ActiveRecord::Migration[5.2]
  def change
    create_table :wastes do |t|
      t.references :product, foreign_key: true
      t.references :production, foreign_key: true
      t.float :quantity
      t.string :unit

      t.timestamps
    end
  end
end
