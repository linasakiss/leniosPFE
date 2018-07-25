class CreateCompanyUsers < ActiveRecord::Migration[5.0]
  def change
    create_table :company_users do |t|
      t.integer :user_id
      t.integer :company_id
    end

    add_index :company_users, :user_id
    add_index :company_users, :company_id
  end
end
