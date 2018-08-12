class CreateOrders < ActiveRecord::Migration[5.2]
  def change
    create_table :orders do |t|
      t.integer :number
      t.references :customer, foreign_key: true
      t.integer :step
      t.datetime :duedate
      t.string :priority
      t.string :note
      t.string :color
      t.references :company, foreign_key: true
      t.timestamps
    end
  end
end
