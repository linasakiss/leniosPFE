class AddFirstnameAndLastNameToAdminusers < ActiveRecord::Migration[5.2]
  def change
    add_column :adminusers, :firstname, :string, default: '', null: false
    add_column :adminusers, :lastname, :string, default: '', null: false
  end
end
