module Bi
  module CustomBi
    class PanelsController < BiController
      before_action :set_dashboard, except: %i[update]
      before_action :set_panel, except: %i[new create update]

      def new
        @panel = Panel.new
      end

      def create
        @panel = Panel.new(panel_params)
        if @panel.save
          redirect_to bi_custom_bi_dashboard_path(@dashboard), notice: t('.notice')
        else
          render :new
        end
      end

      def edit; end

      def update
        @dashboard = Dashboard.find(panel_params[:dashboard_id])
        @panel = @dashboard.panels.find(params[:id])
        if @panel.update(panel_params)
          redirect_to bi_custom_bi_dashboard_path(@dashboard), notice: t('.notice')
        else
          render :edit, alert: t('.alert')
        end
      end

      def destroy
        if @panel.destroy
          redirect_to bi_custom_bi_dashboard_path(@dashboard), notice: t('.notice')
        else
          redirect_to @panel, alert: t('.alert')
        end
      end

      private

      def set_panel
        @panel = @dashboard.panels.find(params[:id])
      end

      def set_dashboard
        @dashboard = Dashboard.find(params[:dashboard_id])
      end

      def panel_params
        params.require(:panel).permit(:title, :css_class, :path, :dashboard_id)
      end
    end
  end
end
