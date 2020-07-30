namespace :polymorphe_migration do
  require 'progress_bar'

  desc 'Migrating transaction and delivery note relation'
  task migrate_delivery_note_transactions_relation: :environment do
    bar = ProgressBar.new(Company.count)
    ap '------------Migration Existing Transaction_Delivery_note to polymorphic columns------------'
    Company.all.each do |company|
      Apartment::Tenant.switch(company.subdomain) do
        ap "Migrating#{company.name}"
        bar.increment! 1
        Transaction.find_each do |t|
          if t.delivery_note.present?
            t.update_column(:transactionable_type, 'DeliveryNote')
            t.update_column(:transactionable_id, t.delivery_note.id)
          end
        end
      end
    end
  end
end
