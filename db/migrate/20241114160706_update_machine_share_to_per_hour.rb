class UpdateMachineShareToPerHour < ActiveRecord::Migration[6.1]
  def change
    rename_column :machines, :share_per_product, :share_per_hour
  end
end
