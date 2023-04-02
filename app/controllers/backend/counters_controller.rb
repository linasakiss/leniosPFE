module Backend
  class CountersController < BackendController
    def edit
      @counter = Counter.find(params[:id])
    end
  end
end
