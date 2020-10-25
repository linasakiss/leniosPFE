namespace :seed_defaults do
  desc 'seed default roles in tenants'
  task roles: :environment do
    Company.all.each do |company|
      puts "Creating missing default roles in tenant: #{company.subdomain}"
      Apartment::Tenant.switch(company.subdomain) do
        ROLES.each do |role|
          Role.find_or_create_by(name: role)
        end
      end
    end
  end

  desc 'seed default downtime issues in tenants'
  task downtime_issues: :environment do
    Company.all.each do |company|
      puts "Creating missing default downtime issues in tenant: #{company.subdomain}"
      company.seed_downtime_issues
    end
  end
end
