module Backend
  class AlertsController < BackendController
    before_action :set_alerts, only: %i[destroy edit update]

    def index
      @alerts = Alert.all
    end

    def new
      @alert = Alert.new
      @users = User.all
    end

    def create
      @alert = Alert.new(alert_params)
      if @alert.save
        redirect_to alerts_path, notice: t('.Alerts were successfully created')
      else
        @users = User.all
        @alert.errors.add(:notified_user_ids, t('.must be selected'))
        render :new
      end
    end

    def destroy
      if @alert.destroy
        redirect_to alerts_path
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @users = User.all
      @alert.notified_user_ids ||= @alert.alertable.try(:id)
    end

    def update
      if @alert.update(alert_params)
        redirect_to alerts_path, notice: t('.Alert was successfully updated')
      else
        render :edit, status: :unprocessable_entity
      end
    end

    private

    def set_alerts
      @alert = Alert.find(params[:id])
    end

    def alert_params
      params.require(:alert).permit(:alertable_type, :alertable_id, :max_value, :threshold, :min_value, :alert_type, :activated, notified_user_ids: [])
    end
  end
end
