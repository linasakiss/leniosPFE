module Backend
  class NotificationsController < BackendController
    def index
      @notifications = Notification.where(origin_type: 'Alert')
    end

    def iot_notification
      @unread_notifications = Notification.where(read: [false, nil], origin_type: 'Alert')
      @unread_notifications.update_all(read: true)  # Mark notifications as read if needed
    end

    def mark_as_read
      @notification = Notification.find(params[:id])
      if @notification.update(read: true)
        redirect_to params[:redirect_to] || root_path, notice: 'Notification marked as read.'
      else
        redirect_to root_path, alert: 'Failed to mark notification as read.'
      end
    end

    private

    def notification_params
      params.require(:notification).permit(:message, :origin_type, :origin_id, :read)
    end
  end
end
