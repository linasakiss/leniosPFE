module Manufacturing
  class SmartPlannerController < ManufacturingController
    before_action :check_feature_active?
    before_action :find_product, except: :index
    before_action :max_range

    def index
      @producable_products = Product.includes(:picture_attachment).finished.limit(50)
      @machines = Machine.undeleted_machine
    end

    def overview
      @producable_products = Product.finished.includes(:picture_attachment)
    end

    def show
      # @product.calculate_max_producable_quantities
      @components = @product.components
      @planned_workorders = @product.planned_workorders.includes(:machine)
      @unplanned_pending_workroders = @product.unplanned_pending_workroders
    end

    def update_workorder
      @workorder = Workorder.find_by(uuid: params[:id])
      @machines = Machine.undeleted_machine

      SmartPlanner::Workorder.update!(@workorder, workorder_params)
    end

    def add_workorder
      @machines = Machine.undeleted_machine
      SmartPlanner::Workorder.add!(@product)
    end

    def add_demand
      @line_item = SmartPlanner::Demand.add!(@product)
    end

    def update_demand
      @line_item = DemandLineItem.find_by(uuid: params[:id])
      return if @line_item.order

      SmartPlanner::Demand.update!(@line_item, line_item_params)
    end

    def estimated_stock_level_chart
      @stock_level = ::SmartPlanner::StockLevels.new(@product, max_range)
      positive, negative = @stock_level.estimate_by_day!

      render json: [
        { name: 'positive_stock_level', data: positive },
        { name: 'negative_stock_level', data: negative }
      ].chart_json
    end

    private

    def check_feature_active?
      return redirect_to production_board_path, alert: 'Permission Denied!' unless @current_company.manufacturing_smart_planner_feature
    end

    def max_range
      @max_range = Time.zone.today + 1.month
    end

    def find_product
      @product = Product.find_by(uuid: params[:id])
    end

    def workorder_params
      params.require(:workorder).permit(:id, :quantity, :duedate, :machine_id)
    end

    def line_item_params
      params.require(:demand_line_item).permit(:id, :quantity, :duedate)
    end
  end
end
