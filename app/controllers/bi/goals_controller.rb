module Bi
  class GoalsController < BackendController
    before_action :set_goal, only: %i[edit update destroy]
    def index
      @goals = Goal.all
    end

    def new
      @goal = Goal.new
    end

    def create
      @goal = Goal.new(goal_params)
      if @goal.save
        redirect_to bi_goals_path, notice: t('.notice')
      else
        render :new
      end
    end

    def edit; end

    def update
      if @goal.update(goal_params)
        redirect_to bi_goals_path, notice: t('.notice')
      else
        render :edit
      end
    end

    def destroy
      @goal.destroy
      redirect_to bi_goals_path, notice: t('.notice')
    end

    private

    def set_goal
      @goal = Goal.find params[:id]
    end

    def goal_params
      params.require(:goal).permit(:name, :target, :goalable_id, :goalable_type, :goal_timeframe, :goal_type, :year, :month, :cumulative_target)
    end
  end
end
