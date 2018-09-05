class AddDateToProductions < ActiveRecord::Migration[5.2]
  def change
    add_column :productions, :date, :datetime
  end
end
