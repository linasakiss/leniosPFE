class CreateSubscriptionTypes < ActiveRecord::Migration[5.2]
  def change
    create_table :subscription_types do |t|
      t.string :name
      t.integer :user_included, default: 0
      t.float :base_price, default: 0.0
      t.boolean :ordering, default: false
      t.boolean :manufacturing, default: false
      t.boolean :stock, default: false

      t.timestamps
    end
  end
end
