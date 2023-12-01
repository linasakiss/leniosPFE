module Backend
  class WarehousesController < BackendController
    before_action :find_warehouse, only: %i[show edit update destroy]

    # DEPRECATED !!
    def index
      @warehouses = Warehouse.undeleted_warehouse.filtred_params(params).order(id: :asc)
    end

    # TODO: Move to stock module
    def show
      @transaction = @warehouse.transactions.new
      @warehouses_products = @warehouse.warehouses_products.includes(:product).order(quantity: :desc).paginate(per_page: 100, page: params[:page])
      @transactions = @warehouse.transactions.ordred.limit(5)
      @warehouses = @warehouse.warehouse_areas
    end

    # TODO: Move to stock module
    def new
      @warehouse = Warehouse.new
    end

    # TODO: Move to stock module
    def edit; end

    # TODO: Move to stock module
    def create
      @warehouse = Warehouse.new(warehouse_params)
      if @warehouse.save
        redirect_to warehouse_path(@warehouse), notice: t('.warehouse_created')
      else
        render 'new', alert: t('.alert')
      end
    end

    # TODO: Move to stock module
    def update
      if @warehouse.update(warehouse_params)
        redirect_to @warehouse
      else
        render 'edit', alert: t('.alert')
      end
    end

    # TODO: Move to stock module
    def destroy
      @warehouse.soft_delete
      redirect_to warehouses_path, notice: t('.warehouse_destroyed')
    end

    private

    def find_warehouse
      @warehouse = Warehouse.find(params[:id])
    end

    def warehouse_params
      params.require(:warehouse).permit(:name, :description, :note, :reference, warehouse_area_ids: [])
    end
  end
end
