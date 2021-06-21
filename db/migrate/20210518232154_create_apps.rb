class CreateApps < ActiveRecord::Migration[5.2]
  def change
    create_table :apps do |t|
      t.string :name, default: '', null: false
      t.string :api_key, default: '', null: false
      t.string :access_token, default: '', null: false
      t.string :encrypted_password, default: '', null: false
      t.uuid :uuid, default: 'uuid_generate_v4()', null: false, index: true
      t.references :user, foreign_key: true
      t.timestamps
    end
  end
end
