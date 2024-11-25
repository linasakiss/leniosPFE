class AddPasswordChangedToUsers < ActiveRecord::Migration[5.2]
  def up
    add_column :users, :password_changed, :boolean, default: true
    add_column :users, :terms_accepted, :hstore
    add_column :portal_users, :status, :integer
    remove_column :users, :company_id
    add_column :users, :company_id, :bigint
    assign_company_for_existing_users
  end

  def down
    remove_column :users, :company_id
    remove_column :users, :password_changed
    remove_column :users, :terms_accepted
    remove_column :portal_users, :status
    add_reference :users, :company, foreign_key: { to_table: 'public.companies' }
    assign_company_for_existing_users
  end

  private

  def assign_company_for_existing_users
    company = Company.find_by(subdomain: Apartment::Tenant.current)

    User.undeleted_user.all.each do |user|
      user.update(company: company)
    end
  end
end
