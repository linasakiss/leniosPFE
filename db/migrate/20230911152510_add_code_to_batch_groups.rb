class AddCodeToBatchGroups < ActiveRecord::Migration[6.1]
  def change
    add_column :batch_groups, :code, :string
  end
end
