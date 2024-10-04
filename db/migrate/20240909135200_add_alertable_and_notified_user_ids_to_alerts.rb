class AddAlertableAndNotifiedUserIdsToAlerts < ActiveRecord::Migration[6.1]
  def change
    add_reference :alerts, :alertable, polymorphic: true, index: true
    add_column :alerts, :notified_user_ids, :integer, array: true, default: []
  end
end
