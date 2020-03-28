class CreatePortalUsers < ActiveRecord::Migration[5.2]
  def change
    create_table :portal_users do |t|
      t.references :portal, foreign_key: true
      t.uuid :user_uuid, index: true
      t.string :password

      t.timestamps
    end
  end
end
