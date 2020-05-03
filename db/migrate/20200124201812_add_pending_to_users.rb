class AddPendingToUsers < ActiveRecord::Migration[5.2]
  def change
    add_column :users, :pending, :boolean, default: false, index: true
  end
end
