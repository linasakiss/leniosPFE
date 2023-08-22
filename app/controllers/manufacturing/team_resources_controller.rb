module Manufacturing
  class TeamResourcesController < ManufacturingController
    before_action :find_team
    before_action :find_team_resource, only: %i[edit update destroy]

    def new
      @team_resource = @team.team_resources.new
      @machines = @team.area ? @team.area.machines : Machine.undeleted_machine
    end

    def edit
      @machines = @team.area ? @team.area.machines : Machine.undeleted_machine
    end

    def create
      @team_resource = @team.team_resources.new(team_resource_params)
      if @team_resource.save
        redirect_to team_path(@team)
      else
        render :new
      end
    end

    def update
      if @team_resource.update(team_resource_params)
        redirect_to team_path(@team)
      else
        render :edit
      end
    end

    def destroy
      if @team_resource.destroy
        redirect_to team_path(@team)
      else
        render :index
      end
    end

    private

    def team_resource_params
      params.require(:team_resource).permit(:function_id, :number, machine_ids: [])
    end

    def find_team_resource
      @team_resource = TeamResource.find(params[:id])
    end

    def find_team
      @team = Team.find(params[:team_id])
    end
  end
end
