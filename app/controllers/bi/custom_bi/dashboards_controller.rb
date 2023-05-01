module Bi
  module CustomBi
    class DashboardsController < BiController
      before_action :set_dashboard, only: %w[show edit edit update destroy]

      def index
        @dashboards = Dashboard.filtred_params(params).all.order(created_at: :asc)
      end

      def show; end

      def new
        @dashboard = Dashboard.new
      end

      def create
        @dashboard = Dashboard.new(dashboard_params)

        if @dashboard.save
          redirect_to bi_custom_bi_dashboard_path(@dashboard), notice: t('.notice')
        else
          render :new
        end
      end

      def edit; end

      def update
        if @dashboard.update(dashboard_params)
          redirect_to bi_custom_bi_dashboards_path, notice: t('.notice')
        else
          render :edit, alert: t('.alert')
        end
      end

      def destroy
        if @dashboard.destroy
          redirect_to bi_custom_bi_dashboards_path, notice: t('.notice')
        else
          redirect_to @dashboard, alert: t('.alert')
        end
      end

      private

      def set_dashboard
        @dashboard = Dashboard.find(params[:id])
      end

      def dashboard_params
        params.require(:dashboard).permit(:name)
      end
    end
  end
end
