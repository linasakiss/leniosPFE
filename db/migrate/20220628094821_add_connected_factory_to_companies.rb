class AddConnectedFactoryToCompanies < ActiveRecord::Migration[5.2]
  def change
    add_column :companies, :connected_factory, :boolean, default: false
    add_column :machines, :ot_counter_active, :boolean, default: false
  end
end
