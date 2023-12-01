class AddReferenceToProductions < ActiveRecord::Migration[6.1]
  def change
    add_column :productions, :reference, :string
  end
end
