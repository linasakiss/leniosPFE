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
      @warehouse_data = generate_warehouse_data
    end

    def generate_warehouse_data
      @warehouses = @warehouse.warehouse_areas
                              .includes(
                                :warehouses_products,
                                :products,
                                warehouse_areas: {
                                  warehouses_products: :product
                                }
                              )
                              .order(id: :asc)

      @warehouses.map do |warehouse|
        warehouses_products = warehouse_warehouses_products(warehouse)
        {
          warehouse: warehouse,
          is_warehouse_area: warehouse.warehouse_areas.any?,
          products: fetch_products_with_alerts(warehouses_products),
          alert_counts: count_alerts(warehouses_products)
        }
      end
    end

    def warehouse_warehouses_products(warehouse)
      if warehouse.warehouse_areas.any?
        warehouse.warehouse_areas.flat_map(&:warehouses_products)
      else
        warehouse.warehouses_products
      end
    end

    def fetch_products_with_alerts(warehouses_products)
      product_quantities = warehouses_products.group_by(&:product).transform_values do |wps|
        wps.sum(&:quantity)
      end

      product_quantities.map do |product, total_quantity|
        {
          product_name: product.name,
          quantity: total_quantity,
          stock_max_alert: warehouses_products.any? { |wp| wp.product_id == product.id && wp.stock_max_alert_exists },
          stock_min_alert: warehouses_products.any? { |wp| wp.product_id == product.id && wp.stock_min_alert_exists },
          dlc_alert: warehouses_products.any? { |wp| wp.product_id == product.id && wp.dlc_alert_exists }
        }
      end
    end

    def count_alerts(warehouses_products)
      {
        alert_count: warehouses_products.count(&:stock_max_alert_exists) + warehouses_products.count(&:stock_min_alert_exists) + warehouses_products.count(&:dlc_alert_exists)
      }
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
