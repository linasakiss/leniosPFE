module Stock
  class BatchesController < StockController
    before_action :set_batch, only: %i[show print_qr update_printer show]
    before_action :set_paper_trail_whodunnit

    def user_for_paper_trail
      current_user.email
    end

    def history
      @batch = Batch.find(params[:id])
      @versions = @batch.versions.includes(:item).reverse
    end

    def index
      @batches = Batch.available.filtred_params(params)

      respond_to do |format|
        format.js
        format.html do
          @batches = @batches.paginate(page: params[:page], per_page: 100)
          @unavailable_batches = Batch.unavailable.filtred_params(params).paginate(page: params[:page], per_page: 100)
          @rejected_batches = Batch.rejected.filtred_params(params).paginate(page: params[:page], per_page: 100)
        end
      end
    end

    def find_batch_by_number
      # Log the parameter to debug the issue
      Rails.logger.info("Searching for batch with lot number: #{params[:search]}")
      @batch = Batch.find_by(number: params[:search])

      respond_to do |format|
        if @batch
          format.json { render json: @batch }
        else
          format.json { render json: { error: 'Batch not found' }, status: :not_found }
        end
      end
    end

    def show
      @data = ConsumedArticle.recussion_batch(@batch.id)
      @transactions = @batch.transactions.includes(:product, :user, :quality_checks, :transactorable, :delivery_note, :warehouse, order: [:customer]).order(date: :desc)
      @transactions.each { |t| t.quality_checks = t.quality_checks.select(&:assigned?) }
      @transaction_custom_props = CustomProperty.where(related_model: 'Transaction').to_a
    end

    def print_qr
      @printer = @batch.printer || @batch.transactions&.first&.warehouse&.printer
      return render 'print_label_mobile', layout: false if @printer.local?

      print_with_api
    end

    def update_printer
      printer = Printer.find(params[:printer_id])

      if @batch.update(printer: printer)
        redirect_to batch_path(@batch), notice: t('stock.batches.update_printer.success')
      else
        redirect_to batch_path(@batch), alert: t('stock.batches.update_printer.failure')
      end
    end

    def update_quality_status
      @batch = Batch.find(params[:id])
      if @batch.update(batch_params)
        redirect_to new_quality_control_warehouse_transactions_path(
          warehouse_id: @batch.transactions.last&.warehouse_id,
          product_id: @batch.product.id,
          transaction_id: @batch.transactions.last&.id
        ), notice: t('.updated_successfully')
      else
        redirect_back fallback_location: quality_report_batch_path(@batch), alert: t('.update_failed')
      end
    end

    def quality_report
      @batch = Batch.find(params[:id])
      @warehouse = Warehouse.find(params[:warehouse_id])
      render template: 'backend/transactions/quality_report'
    end

    def export_excel
      @batches = Batch.includes(:product).order('products.reference ASC, batches.created_at ASC').filtred_params(params)
      state = params[:state].to_sym
      case state
      when :available
        @batches = @batches.available
      when :unavailable
        @batches = @batches.unavailable
      when :rejected
        @batches = @batches.rejected
      end

      package = BatchesExportService.new(state, @batches).call

      filename = "Batches #{Time.zone.now.strftime('%Y%m%d_%H%M%S')}(#{state.capitalize}).xlsx"
      send_data package.to_stream.read, filename: filename, type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    end

    def expiration_date
      batch = Batch.find(params[:id])
      render json: { expiration_date: batch.expiration_date&.to_date&.strftime('%Y-%m-%d') }
    end

    private

    def set_batch
      @batch = Batch.find params[:id]
    end

    def print_with_api
      @url = Printer.find(@batch.transactions.first.warehouse.printer_id)&.url if @batch.transactions.first&.warehouse
      label_data = {
        "text": {
          "title": @batch.number.to_s,
          "greet": @batch.product.name.to_s,
          "company": 'Powered by Quermes',
          "qrCode": @batch.details_to_print.to_json,
          "lines": [
            { "label": 'Quantity', "value": @batch.quantity },
            { "label": "Date d'éxpiration", "value": @batch.expiration_date.strftime('%d/%m/%Y') || 'N/A' }
          ]
        }
      }

      if @url
        response = Faraday.post(@url) do |req|
          req.headers['Content-Type'] = 'application/json'
          req.body = label_data.to_json
        end
        redirect_to(params[:back_url] || batch_path(@batch),
                    notice: response.status == 200 ? t('stock.batches.print.label_printed_successfully') : nil,
                    alert: response.status == 200 ? nil : t('stock.batches.print.an_error_has_been_occured'))
      else
        redirect_to params[:back_url] || batch_path(@batch), alert: t('stock.batches.print.printer_not_found')
      end
    end

    def batch_params
      params.require(:batch).permit(:next_quality_check_date, :quality_check_validated)
    end
  end
end
