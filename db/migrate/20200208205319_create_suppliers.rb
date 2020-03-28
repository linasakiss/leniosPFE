class CreateSuppliers < ActiveRecord::Migration[5.2]
  def change
    create_table :suppliers do |t|
      t.string :name
      t.string :contact_name
      t.string :email
      t.string :telephone
      t.string :portal_url
      t.uuid :uuid, default: 'uuid_generate_v4()', null: false, index: true, unique: true

      t.timestamps
    end
  end
end
