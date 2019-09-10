namespace :roles do
  require 'progress_bar'

  desc 'Create roles in tenants'
  task assign_adminitrators_to_company_users: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        User.all.each do |user|
          user.add_role(:administrator)
        end
      end
    end
  end

  desc 'Assign administrator role'
  task assign_adminitrators_to_company_users: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        User.first(3).each do |user|
          user.add_role(:administrator)
        end
      end
    end
  end
end
