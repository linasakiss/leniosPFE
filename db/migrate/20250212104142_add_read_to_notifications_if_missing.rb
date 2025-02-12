class AddReadToNotificationsIfMissing < ActiveRecord::Migration[6.1]
  def up
    return if column_exists?(:notifications, :read)

    add_column :notifications, :read, :boolean, default: false
  end

  def down
    return unless column_exists?(:notifications, :read)

    remove_column :notifications, :read
  end
end
