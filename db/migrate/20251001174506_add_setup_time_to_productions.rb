class AddSetupTimeToProductions < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :setup_time, :float
  end
end
