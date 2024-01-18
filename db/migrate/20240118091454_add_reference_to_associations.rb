class AddReferenceToAssociations < ActiveRecord::Migration[6.1]
  def change
    add_column :associations, :reference, :string
  end
end
