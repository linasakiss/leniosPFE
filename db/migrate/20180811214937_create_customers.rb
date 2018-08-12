class CreateCustomers < ActiveRecord::Migration[5.2]
  def change
    create_table :customers do |t|
      t.string     :name
      t.string     :contact_name
      t.string     :telephone
      t.string     :email
      t.references :company, foreign_key: true

      t.timestamps
    end
  end
end
