class CreateEnergies < ActiveRecord::Migration[6.1]
  def change
    create_table :energies do |t|
      t.float :consumption_energy

      t.timestamps
    end
  end
end
