class AddToleranceToAssociations < ActiveRecord::Migration[6.1]
  def change
    add_column :associations, :tolerance, :float, default: 0.0
  end
end
