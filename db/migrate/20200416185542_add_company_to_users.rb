class AddCompanyToUsers < ActiveRecord::Migration[5.2]
  def up
    add_reference :users, :company, foreign_key: { to_table: 'public.companies' }
    assign_company_for_existing_users
  end

  def down
    remove_column :users, :company_id
  end

  private

  def assign_company_for_existing_users
    company = Company.find_by(subdomain: Apartment::Tenant.current)

    User.undeleted_user.all.each do |user|
      user.update(company: company)
    end
  end
end
