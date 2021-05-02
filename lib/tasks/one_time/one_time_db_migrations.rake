namespace :one_time_db do
  desc 'calculate and save all workorders produced quantities'
  task migrate_workorder_produced_quantity: :environment do
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        Workorder.all.each do |wo|
          wo.productions.first&.calculate_produced_quantity
        end
      end
    end
  end
end
