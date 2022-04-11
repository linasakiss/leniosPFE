module Bi
  class GoalsController < BackendController
    before_action :set_goal, only: %i[edit update destroy]

    def index
      @goals = Goal.current.all
    end

    def history
      params[:selected_year] = Time.zone.now.year unless params[:selected_year]
      @monthly_goals = ProductCategory.all.each_with_object({}) do |product_category, hash|
        current_year_goals = product_category.goals.where(goal_timeframe: :monthly, goal_type: :production_quantity, year: params[:selected_year])
        next if current_year_goals.count.zero?

        hash[product_category] = current_year_goals
      end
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
      params.require(:goal).permit(:name, :target, :goalable_id, :goalable_type, :goal_timeframe, :goal_type, :year, :month)
    end
  end
end
