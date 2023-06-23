class CreateComments < ActiveRecord::Migration[6.1]
  def change
    create_table :comments do |t|
      t.uuid :uuid, default: 'uuid_generate_v4()', null: false, index: true
      t.text :content
      t.integer :portal_user_id
      t.integer :portal_order_id
      t.integer :company_id
      t.integer :order_id
      t.integer :user_id
      t.boolean :read
      t.timestamps
    end
  end
end
