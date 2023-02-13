class AddProductivityToProductions < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :productivity, :float
  end
end
