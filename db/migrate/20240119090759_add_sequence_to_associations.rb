class AddSequenceToAssociations < ActiveRecord::Migration[6.1]
  def change
    add_column :associations, :sequence, :float
  end
end
