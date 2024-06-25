module Manufacturing
  class IterationsController < ManufacturingController
    def check_previous_allocations
      iteration = Iteration.find(params[:id])
      check = iteration.check_allocation(params[:component_id])

      render json: check, status: :ok
    end
  end
end
