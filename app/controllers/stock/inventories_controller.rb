module Stock
  class InventoriesController < StockController
    before_action :set_warehouse
    before_action :set_inventory, only: %i[show confirm destroy generate_pdf form_pdf_download]

    def new
      @inventory = @warehouse.inventories.new
      @products = Product.all
    end

    def show; end

    def form_pdf_download; end

    def create
      @inventory = @warehouse.inventories.new(inventory_params)
      if @inventory.save
        redirect_to warehouse_inventory_path(@warehouse, @inventory), notice: t('.notice')
      else
        @products = Product.all
        render :new, alert: t('.alert')
      end
    end

    def confirm
      return redirect_to warehouse_inventory_path(@warehouse), alert: t('.already_confirmed_alert') if @inventory.confirmed?

      @inventory.update_column(:sync_stock, true) if params[:sync_stock] == '1'
      @inventory.update_column(:sync_stock, false) if params[:sync_stock] == '0'
      if @inventory.confirm!
        redirect_to warehouse_inventory_path(@warehouse, @inventory), notice: t('.notice')
      else
        redirect_to warehouse_inventory_path(@warehouse, @inventory), notice: t('.alert')
      end
    end

    def destroy
      return redirect_to warehouse_path(@warehouse), alert: t('.already_confirmed_alert') if @inventory.confirmed?

      if @inventory.destroy
        redirect_to warehouse_path(@warehouse), notice: t('.notice')
      else
        redirect_to warehouse_path(@warehouse), notice: @inventory.errors.full_messages.join(' | ')
      end
    end

    def generate_pdf
      buy_price = params[:buy_price]
      sell_price = params[:sell_price]
      bad_values = params[:bad_values]
      min_quantity = params[:min_quantity]
      max_quantity = params[:max_quantity]
      file_name = "#{t('activerecord.models.inventory')}_#{@inventory.number}.pdf"
      pdf = InventoryPdf.new(@inventory, @current_company, buy_price, sell_price, min_quantity, max_quantity)
      send_data pdf.render,
                filename: file_name,
                type: 'application/pdf',
                disposition: 'inline'
    end

    private

    def set_inventory
      @inventory = @warehouse.inventories.find(params[:id])
    end

    def set_warehouse
      @warehouse = Warehouse.undeleted_warehouse.find params[:warehouse_id]
    end

    def inventory_params
      params.require(:inventory).permit(:warehouse_id, :date, :user_id, :number, inventory_items_attributes: %i[id product_id quantity _destroy])
    end
  end
end
