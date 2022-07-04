module Ordering
  class CustomersImportsController < OrderingController
    def new
      @customers_import = Importers::CustomersImport.new
    end

    def create
      @customers_import = Importers::CustomersImport.new(customers_import_params)
      if @customers_import.save
        redirect_to customers_path, notice: t('.notice')
      else
        redirect_to customers_path, alert: @customers_import.errors.full_messages.join(', ')
      end
    end

    private

    def customers_import_params
      params.require(:customers_import).permit(:file)
    end
  end
end
