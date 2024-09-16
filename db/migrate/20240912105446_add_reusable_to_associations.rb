class AddReusableToAssociations < ActiveRecord::Migration[6.1]
  def change
    add_column :associations, :reusable, :boolean
  end
end
