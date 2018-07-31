class CreateDraftCompanies < ActiveRecord::Migration[5.2]
  def change
    create_table :draft_companies do |t|
      t.string :subdomain
      t.string :name

      t.timestamps
    end
  end
end
