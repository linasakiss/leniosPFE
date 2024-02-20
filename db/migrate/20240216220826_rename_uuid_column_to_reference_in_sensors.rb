class RenameUuidColumnToReferenceInSensors < ActiveRecord::Migration[6.1]
  def change
    rename_column :sensors, :uuid, :reference
    add_index :sensors, :reference
  end
end
