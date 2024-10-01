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
      @printer = @batch.printer
      return render 'print_label' if @printer.local?

      print_with_api
    end

    private

    def print_with_api
      @url = Printer.find(@batch.printer_id)&.url if @batch.printer_id

      if @url
        uri = URI.parse(@url)
        params = CGI.parse(uri.query)

        variables = JSON.parse(params['variables'].first)
        qr_code = JSON.parse(variables['QRCODE'])

        qr_code['productname'] = @batch.product.name if @batch.product.name.present?
        qr_code['lot'] = (@batch.number.presence || qr_code['lot'])
        qr_code['quantity'] = @batch.quantity if @batch.quantity.present?

        variables['QRCODE'] = qr_code.to_json
        params['variables'] = variables.to_json

        new_query = URI.encode_www_form(params)
        new_url = "#{uri.scheme}://#{uri.host}#{uri.path}?#{new_query}"

        response = Faraday.post(new_url)

        if response.status == 200
          redirect_to batch_path(@batch), notice: t('.label_printed_successfully')
        else
          redirect_to batch_path(@batch), alert: t('.an_error_has_been_occured')
        end
      else
        redirect_to batch_path(@batch), alert: t('.printer_not_found')
      end
    end

    def set_batch
      @batch = Batch.find params[:id]
    end
  end
end
