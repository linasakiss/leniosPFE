class RenameIntegrationsJsonbField < ActiveRecord::Migration[5.2]
  def change
    rename_column :integrations, :jsonb, :hidden_fields
    add_column :integrations, :flow_parameters, :jsonb, null: false, default: '{}'
  end
end
