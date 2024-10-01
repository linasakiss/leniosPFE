module Stock
  class BatchesController < StockController
    before_action :set_batch, only: %i[show print_qr]
    before_action :set_paper_trail_whodunnit

    def user_for_paper_trail
      current_user.email
    end

    def history
      @batch = Batch.find(params[:id])
      @versions = @batch.versions.reverse
    end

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

    def print_qr
      @url = Printer.find(@batch.printer_id)&.url if @batch.printer_id

      if @url
        response = Faraday.post(@url) do |req|
          req.headers['Content-Type'] = 'application/json'
          req.body = label_data.to_json
        end
        if response.status == 200
          redirect_to batch_path(@batch), notice: t('.label_printed_successfully')
        else
          redirect_to batch_path(@batch), alert: t('.an_error_has_been_occured')
        end
      else
        redirect_to batch_path(@batch), alert: t('.printer_not_found')
      end
    end

    private

    def set_batch
      @batch = Batch.find params[:id]
    end
  end
end
