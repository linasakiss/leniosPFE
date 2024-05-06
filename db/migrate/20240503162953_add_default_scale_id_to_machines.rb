class AddDefaultScaleIdToMachines < ActiveRecord::Migration[6.1]
  def change
    add_column :machines, :default_scale_id, :integer
  end
end
