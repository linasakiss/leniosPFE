class AddNoteToPortalProducts < ActiveRecord::Migration[5.2]
  def change
    add_column :portal_products, :note, :string
  end
end
