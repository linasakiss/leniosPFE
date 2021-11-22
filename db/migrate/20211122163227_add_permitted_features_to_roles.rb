class AddPermittedFeaturesToRoles < ActiveRecord::Migration[5.2]
  def up
    add_column :roles, :permitted_modules, :jsonb, null: false, default: '{}'
    add_column :roles, :permitted_actions, :jsonb, null: false, default: '{}'

    Company.find_by(subdomain: Apartment::Tenant.current).tap do |current_company|
      current_company&.create_roles
    end
  end

  def down
    remove_column :roles, :permitted_modules, :jsonb
    remove_column :roles, :permitted_actions, :jsonb
  end
end
