module Backend
  class WarehousesController < BackendController
    before_action :find_warehouse, only: %i[show edit update destroy]

    def index
      @warehouses = Warehouse.all.filtred_params(params)
    end

    def show
      @transaction = @warehouse.transactions.new
      @warehouses_products = @warehouse.warehouses_products.includes(:product).paginate(per_page: 100, page: params[:page])
      @transactions = @warehouse.transactions.last(5).reverse
    end

    def new
      @warehouse = Warehouse.new
    end

    def edit; end

    def create
      @warehouse = Warehouse.new(warehouse_params)
      if @warehouse.save
        redirect_to warehouses_path, notice: t('.warehouse_created')
      else
        render 'new', alert: t('.alert')
      end
    end

    def update
      if @warehouse.update(warehouse_params)
        redirect_to @warehouse
      else
        render 'edit', alert: t('.alert')
      end
    end

    def destroy
      @warehouse.destroy
      redirect_to warehouses_path, notice: t('.warehouse_destroyed')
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
