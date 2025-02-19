module Manufacturing
  class TeamsController < ManufacturingController
    before_action :find_team, only: %i[edit update destroy show]

    def index
      @teams = Team.all.includes(:shift, :area)
    end

    def new
      @team = Team.new
    end

    def edit; end

    def create
      @team = Team.new(team_params)
      if @team.save
        redirect_to team_path(@team)
      else
        render :new
      end
    end

    def show; end

    def update
      if @team.update(team_params)
        redirect_to teams_path
      else
        render :edit
      end
    end

    def destroy
      if @team.destroy
        redirect_to teams_path
      else
        render :index
      end
    end

    private

    def team_params
      params.require(:team).permit(:name, :shift_id, :area_id)
    end

    def find_team
      @team = Team.find(params[:id])
    end
  end
end
