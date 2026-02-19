class AddSortToCustomProperties < ActiveRecord::Migration[6.1]
  def change
    add_column :custom_properties, :sort, :integer
  end
end
