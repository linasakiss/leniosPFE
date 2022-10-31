class AddPreferencesToUsers < ActiveRecord::Migration[5.2]
  def change
    add_column :users, :preferences, :jsonb, null: false, default: {}, index: { using: :gin }
  end
end
