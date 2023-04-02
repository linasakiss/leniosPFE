module Backend
  class EnergiesController < BackendController
    def edit
      @energy = Energy.find(params[:id])
    end
  end
end
