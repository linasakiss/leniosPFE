class AddForeignPortalToProducts < ActiveRecord::Migration[5.2]
  def change
    add_column :products, :foreign_portal_id, :bigint
  end
end
