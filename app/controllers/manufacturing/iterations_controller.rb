module Manufacturing
  class IterationsController < ManufacturingController
    def check_previous_allocations
      if @current_company.workorder_iteration_feature
        iteration = Iteration.find(params[:id])
        check = iteration.check_allocation(params[:component_id])
      else
        check = true
      end

      render json: check, status: :ok
    end
  end
end
