class AddNumberToProductions < ActiveRecord::Migration[5.2]
  def change
    add_column :productions, :number, :string
  end
end
