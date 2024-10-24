class AddCoordinatesToMachines < ActiveRecord::Migration[6.1]
  def change
    add_column :machines, :longitude, :float
    add_column :machines, :latitude, :float
  end
end
