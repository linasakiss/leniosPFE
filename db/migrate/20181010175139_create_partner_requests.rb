class CreatePartnerRequests < ActiveRecord::Migration[5.2]
  def change
    create_table :partner_requests do |t|
      t.string :full_name
      t.string :company
      t.string :email
      t.string :telephone
      t.integer :status
      t.references :company_type
      t.timestamps
    end
  end
end
