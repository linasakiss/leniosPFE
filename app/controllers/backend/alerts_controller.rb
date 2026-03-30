require 'will_paginate/array'
module Backend
  class AlertsController < BackendController
    before_action :set_alerts, only: %i[destroy edit update show]
    before_action :find_alert, only: %i[show]

    def index
      @alerts = Alert.all.filtred_params(params).order(:id)
    end

    def stock_picking_notifications
      @notifications = Notification.includes(:origin).where(origin_type: 'StockPicking').order(created_at: :desc)
    end

    def alerts_recheck
      @recheck_transactions = Transaction.joins(:batch, :product).where.not(next_quality_check_date: nil).select(&:recheck_alert?).paginate(page: params[:page], per_page: 20)
    end

    def show; end

    def new
      @alert = Alert.new
      @users = User.undeleted_user.all
    end

    def create
      @alert = Alert.new(alert_params)
      if @alert.save
        redirect_to alerts_path, notice: t('.Alerts were successfully created')
      else
        @users = User.undeleted_user.all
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
      @users = User.undeleted_user.all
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
