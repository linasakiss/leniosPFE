class CreateDemandLineItems < ActiveRecord::Migration[5.2]
  def change
    create_table :demand_line_items do |t|
      t.references :product, foreign_key: true
      t.float :quantity, default: 0
      t.references :order, foreign_key: true
      t.datetime :duedate
      t.integer :demand_days_period, default: 1
      t.integer :status, default: 0
      t.uuid :uuid, default: 'uuid_generate_v4()', null: false, index: true

      t.timestamps
    end
  end
end
