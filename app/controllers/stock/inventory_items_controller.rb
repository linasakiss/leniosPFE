module Stock
  class InventoryItemsController < StockController
    before_action :set_warehouse
    before_action :set_inventory
    before_action :check_for_confirmed_inventory

    def new
      @products = Product.all
      @inventory_item = @inventory.inventory_items.new
      @batches = @warehouse.warehouses_products.map(&:product).flat_map(&:batches).uniq
      @inventory_item.batch_id = params[:batch_id] if params[:batch_id].present?
      @inventory_item.product = @inventory_item.batch.product if @inventory_item.batch.present?
    end

    def create
      @inventory_item = @inventory.inventory_items.new(inventory_item_params)

      if @inventory_item.save
        redirect_to warehouse_inventory_path(@warehouse, @inventory), notice: t('.notice')
      else
        @products = Product.all
        @batches = @warehouse.warehouses_products.map(&:product).flat_map(&:batches).uniq
        render :new, alert: t('.alert')
      end
    end

    def edit
      @inventory_item = InventoryItem.find(params[:id])
      @batches = @warehouse.warehouses_products.map(&:product).flat_map(&:batches).uniq
    end

    def update
      @inventory_item = InventoryItem.find(params[:inventory_item_id])
      if @inventory_item.update(inventory_item_params)
        redirect_to warehouse_inventory_path, notice: t('.item_updated_successfully.')
      else
        @batches = @warehouse.warehouses_products.map(&:product).flat_map(&:batches).uniq
        @products = Product.all
        render :edit
      end
    end

    def destroy
      @inventory_item = @inventory.inventory_items.find(params[:id])
      @inventory_item.destroy
      redirect_to warehouse_inventory_path(@warehouse, @inventory), notice: t('.notice')
    end

    private

    def check_for_confirmed_inventory
      return redirect_to(warehouse_inventory_path(@warehouse, @inventory), alert: t('stock.inventory_items.alerts.impossible_operation')) if @inventory.confirmed?
    end

    def inventory_item_params
      params.require(:inventory_item).permit(:product_id, :quantity, :comment, :batch_id)
    end

    def set_inventory
      @inventory = @warehouse.inventories.find(params[:inventory_id])
    end

    def set_warehouse
      @warehouse = Warehouse.undeleted_warehouse.find params[:warehouse_id]
    end
  end
end
