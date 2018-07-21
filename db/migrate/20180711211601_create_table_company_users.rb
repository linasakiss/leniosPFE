class CreateTableCompanyUsers < ActiveRecord::Migration[5.0]
  def change
    create_table :table_company_users do |t|
      t.integer :company_id
      t.integer :user_id
    end

    add_index :table_company_users, :user_id
    add_index :table_company_users, :company_id
  end
end
