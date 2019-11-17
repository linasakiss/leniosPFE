class CreateSubscriptions < ActiveRecord::Migration[5.2]
  def change
    create_table :subscriptions do |t|
      t.datetime :start_date
      t.datetime :end_date
      t.integer :state, default: 0
      t.float :total_price, default: 0
      t.references :subscription_type, foreign_key: true
      t.references :company, foreign_key: true

      t.timestamps
    end
  end
end
