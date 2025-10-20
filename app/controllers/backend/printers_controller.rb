module Backend
  class PrintersController < BackendController
    def index
      @printers = Printer.includes(:printed_by).all.filtred_params(params)
    end

    def new
      @printer = Printer.new
    end

    def create
      @printer = Printer.new(printer_params)
      if @printer.save
        redirect_to printers_path
      else
        render :new, status: :unprocessable_entity
      end
    end

    def destroy
      @printer = Printer.find(params[:id])
      if @printer.destroy
        redirect_to printers_path
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @printer = Printer.find(params[:id])
    end

    def update
      @printer = Printer.find(params[:id])
      if @printer.update(printer_params)
        redirect_to printers_path
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def printer_params
      params.require(:printer).permit(:name, :url, :uuid, :printed_by_id, :printed_by_type, :printer_type, :width, :height, :barcode, :qr_code, :product_name, :product_reference, :rotate, :font_size, :product_code, :expiration_date, :production_date, :lot, :lot_quantity, :supplier, machine_ids: [], warehouse_ids: [])
    end
  end
end
