module Bi
  class GoalsController < BackendController
    before_action :set_goal, only: %i[edit update destroy]

    def index
      params[:goal_type] = 'production_quantity'
      @goals = Goal.where(goal_timeframe: :monthly, year: Time.zone.now.year, goal_type: 'production_quantity').current.all
    end

    def history
      params[:selected_year] = Time.zone.now.year unless params[:selected_year]
      params[:goal_type] = 'production_quantity' unless params[:goal_type]
      goals = Goal.where(goalable_type: 'ProductCategory', goal_timeframe: :monthly, goal_type: params[:goal_type], year: params[:selected_year]).includes(:goalable)

      @monthly_goals = goals.group_by(&:goalable).transform_values do |goals_array|
        goals_array.group_by(&:month)
      end

      @available_years = Goal.distinct.pluck(:year).sort
    end

    def new
      @goal = Goal.new
    end

    def create
      @goal = Goal.new(goal_params)
      if @goal.save
        redirect_to path_for(goal_params[:goal_type]), notice: t('.notice')
      else
        render :new
      end
    end

    def edit; end

    def update
      if @goal.update(goal_params)
        redirect_to path_for(goal_params[:goal_type]), notice: t('.notice')
      else
        render :edit
      end
    end

    def warehouse_in_quantity_goals
      @goals = Goal.where(goal_timeframe: :monthly, year: Time.zone.now.year, goal_type: 'warehouse_in_quantity').current.all
    end

    def production_quantity_goals
      @goals = Goal.where(goal_timeframe: :monthly, year: Time.zone.now.year, goal_type: 'production_quantity')
    end

    def destroy
      goal_type = @goal.goal_type
      return unless @goal.destroy

      redirect_to path_for(goal_type), notice: t('.notice')
    end

    def cumulative_goal_rate
      goals = Goal.where(goal_timeframe: :monthly, year: Time.zone.now.year, goal_type: params[:goal_type]).includes(:goalable)
      @cumulative_goals_target = goals.sum(:target)
      @cumulative_goals_achievement = goals.sum(:current_achievement)
      @last_year_achievement = 0
      @cumulative_goals_achievement_percentage = @cumulative_goals_achievement.percent_of(@cumulative_goals_target).round(2)
      goals.each do |goal|
        @last_year_achievement += goal.last_year_value
      end

      @last_year_cumulative_goals_achievement_percentage = (@cumulative_goals_achievement - @last_year_achievement).percent_of(@last_year_achievement).round(2)

      render partial: 'cumulative_goal_rate'
    end

    private

    def set_goal
      @goal = Goal.find params[:id]
    end

    def goal_params
      params.require(:goal).permit(:name, :target, :goalable_id, :goalable_type, :goal_timeframe, :goal_type, :year, :month)
    end

    def path_for(goal_type)
      path_methods = {
        'warehouse_in_quantity' => :warehouse_in_quantity_goals_bi_goals_path,
        'production_quantity' => :bi_goals_path
      }
      send(path_methods[goal_type])
    end
  end
end
