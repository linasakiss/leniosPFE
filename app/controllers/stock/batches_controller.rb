module Stock
  class BatchesController < StockController
    def index
      @batches = Batch.available.filtred_params(params)

      respond_to do |format|
        format.js
        format.html do
          @batches = @batches.paginate(page: params[:page], per_page: 100)
          @unavailable_batches = Batch.unavailable.filtred_params(params).paginate(page: params[:page], per_page: 100)
        end
      end
    end

    def show
      @batch = Batch.find params[:id]
    end
  end
end
