module Manufacturing
  class DashboardPanelsController < ManufacturingController
    before_action :set_machine
    before_action :set_dashboard_panel, except: %i[new create]

    def new
      @panel = DashboardPanel.new
    end

    def show; end

    def create
      @panel = DashboardPanel.new(panel_params)
      if @panel.save
        redirect_to dashboard_machine_path(@machine), notice: t('.notice')
      else
        render :new, alert: t('.alert')
      end
    end

    def edit; end

    def update
      if @panel.update(panel_params)
        redirect_to dashboard_machine_path(@machine), notice: t('.notice')
      else
        render :edit, alert: t('.alert')
      end
    end

    def destroy
      if @panel.destroy
        redirect_to dashboard_machine_path(@machine), notice: t('.notice')
      else
        redirect_to @panel, alert: t('.alert')
      end
    end

    private

    def set_machine
      @machine = Machine.find(params[:machine_id])
    end

    def set_dashboard_panel
      @panel = @machine.dashboard_panels.find(params[:id])
    end

    def panel_params
      params.require(:dashboard_panel).permit(:title, :css_class, :path, :machine_id)
    end
  end
end
