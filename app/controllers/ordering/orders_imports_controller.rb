module Ordering
  class OrdersImportsController < OrderingController
    def new
      @orders_import = Importers::OrdersImport.new
    end

    def create
      @orders_import = Importers::OrdersImport.new(orders_import_params)
      if @orders_import.save
        redirect_to orders_path, notice: t('.notice')
      else
        redirect_to orders_path, alert: @orders_import.errors.full_messages.join(', ')
      end
    end

    private

    def orders_import_params
      params.require(:orders_import).permit(:file)
    end
  end
end
