module Backend
  class NotificationsController < BackendController
    def index
      @notifications = Notification.where(origin_type: 'Alert')
    end

    def iot_notification; end

    private

    def notification_params
      params.require(:notification).permit(:message, :origin_type, :origin_id)
    end
  end
end
