class AddReadToNotificationsIfMissing < ActiveRecord::Migration[6.1]
  def up
    unless column_exists?(:notifications, :read)
      add_column :notifications, :read, :boolean, default: false
    end
  end

  def down
    if column_exists?(:notifications, :read)
      remove_column :notifications, :read
    end
  end
end
