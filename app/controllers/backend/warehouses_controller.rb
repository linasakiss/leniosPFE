module Backend
  class WarehousesController < BackendController
    before_action :find_warehouse, only: %i(show edit update destroy)

    def index
      @warehouses = Warehouse.all
    end

    def show
      @transaction = @warehouse.transactions.new
      @warehouses_products = @warehouse.warehouses_products.includes(:product).paginate(per_page: 100, page: params[:page])
      @transactions = @warehouse.transactions.last(5)
    end

    def new
      @warehouse = Warehouse.new
    end

    def edit; end

    def create
      @warehouse = Warehouse.new(warehouse_params)
      if @warehouse.save
        redirect_to @warehouse, notice: 'Entrepot créé avec succès'
      else
        render 'new', alert: 'une erreur a eu lieu'
      end
    end

    def update
      if @warehouse.update(warehouse_params)
        redirect_to @warehouse
      else
        render 'edit', alert: 'une erreur a eu lieu'
      end
    end

    def destroy
      @warehouse.destroy
      redirect_to warehouses_path, notice: 'Entrepot supprimé avec succès'
    end

    private

    def find_warehouse
      @warehouse = Warehouse.find(params[:id])
    end

    def warehouse_params
      params.require(:warehouse).permit(:name, :description)
    end
  end
end
